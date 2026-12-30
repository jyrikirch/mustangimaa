extends RefCounted
## Walking on foot (FR-004): keeps the character out of everything solid. It moves on the ground at SPEED; a step is
## taken one axis at a time and undone on that axis when it would enter a rectangle (grown by the character's radius),
## so the character slides along obstacles. Steps are at most 0.05 s long, shorter than any obstacle is thick, so it
## cannot tunnel through.

const Map = preload("res://src/game/farm_map.gd")

const SPEED := 5.0
const RADIUS := 0.5                          # with a wall behind the character the camera fits in between
const MAX_STEP := 0.05
const CELL := 8.0
const WAY_CELL := 0.5                        # finer than the thinnest fence with room for the character
const WAY_NEAR := 4                          # cells around the character where a way may begin
const HORSE_ROOM := Vector2(0.8, 1.6)        # half width and half length a standing horse takes, with room for the character

var solids: Array[Rect2] = []                # x = world x, y = world z
var _cells := {}
var _grid: AStarGrid2D                       # made when a way around something is first needed


func add(more: Array[Rect2]) -> void:
	solids.append_array(more)
	for r in more:
		var g := r.grow(RADIUS)
		for x in range(floori(g.position.x / CELL), floori(g.end.x / CELL) + 1):
			for y in range(floori(g.position.y / CELL), floori(g.end.y / CELL) + 1):
				var c := Vector2i(x, y)
				if not _cells.has(c):
					_cells[c] = []
				_cells[c].append(g)


func blocked(p: Vector2) -> bool:
	for r: Rect2 in _cells.get(Vector2i(floori(p.x / CELL), floori(p.y / CELL)), []):
		if r.has_point(p):
			return true
	return false


## Whether the character can stand at p at all.
func can_stand(p: Vector2) -> bool:
	return Map.BOUNDS.grow(-RADIUS).has_point(p) and not blocked(p)


## Whether the straight line from a to b touches nothing solid.
func clear(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 0.1)
	for i in n + 1:
		if blocked(a.lerp(b, float(i) / maxi(n, 1))):
			return false
	return true


## The corners of a way from a to b around everything solid, without a itself; empty when there is no way.
func way(a: Vector2, b: Vector2) -> Array:
	if clear(a, b):
		return [b]
	if _grid == null:
		_make_grid()
	var steps := PackedVector2Array()
	for cell in _free_cells(a):
		steps = _grid.get_point_path(cell, Vector2i((b / WAY_CELL).floor()))
		if not steps.is_empty():
			break
	if steps.is_empty():
		return []
	steps[-1] = b
	var out := []
	var here := a
	var at := -1
	while at < steps.size() - 1:      # only the corners that are needed: as far as can be seen, in long looks and then in short ones
		at += 1
		for far in [8, 1]:
			while at + far < steps.size() and clear(here, steps[at + far]):
				at += far
		here = steps[at]
		out.append(here)
	return out


## The cells a way from p can begin in, the nearest first. Right against something the middle of p's own cell is often inside it; then
## the way begins in a cell close by that p can walk to in a straight line.
func _free_cells(p: Vector2) -> Array:
	var own := Vector2i((p / WAY_CELL).floor())
	var out := []
	for x in range(own.x - WAY_NEAR, own.x + WAY_NEAR + 1):
		for y in range(own.y - WAY_NEAR, own.y + WAY_NEAR + 1):
			var cell := Vector2i(x, y)
			if _grid.is_in_boundsv(cell) and not _grid.is_point_solid(cell) and clear(p, _grid.get_point_position(cell)):
				out.append(cell)
	out.sort_custom(func(c, d): return p.distance_squared_to(_grid.get_point_position(c)) < p.distance_squared_to(_grid.get_point_position(d)))
	return out


func _make_grid() -> void:
	_grid = AStarGrid2D.new()
	var corner := Vector2i((Map.BOUNDS.position / WAY_CELL).floor())
	_grid.region = Rect2i(corner, Vector2i((Map.BOUNDS.end / WAY_CELL).ceil()) - corner)
	_grid.cell_size = Vector2.ONE * WAY_CELL
	_grid.offset = Vector2.ONE * WAY_CELL / 2.0
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for r in solids:
		var g := r.grow(RADIUS)
		var from := Vector2i((g.position / WAY_CELL - Vector2(0.5, 0.5)).ceil())
		var to := Vector2i((g.end / WAY_CELL - Vector2(0.5, 0.5)).floor())
		_grid.fill_solid_region(Rect2i(from, to - from + Vector2i.ONE).intersection(_grid.region))


## Where a walk from p in direction dir (length up to 1) ends after delta seconds. horses: the horses to go around.
func walk(p: Vector2, dir: Vector2, delta: float, horses: Array) -> Vector2:
	var left := delta
	while left > 0.0:
		var dt := minf(left, MAX_STEP)
		left -= dt
		p = _step(p, dir * SPEED * dt, horses)
	return p


func _step(p: Vector2, move: Vector2, horses: Array) -> Vector2:
	var area := Map.BOUNDS.grow(-RADIUS)
	var x := Vector2(clampf(p.x + move.x, area.position.x, area.end.x), p.y)
	if blocked(x) or _into_horse(p, x, horses):
		x = p
	var z := Vector2(x.x, clampf(x.y + move.y, area.position.y, area.end.y))
	return x if blocked(z) or _into_horse(x, z, horses) else z


## A standing horse is walked around: a step may lead away from its middle, never closer, so nobody is ever stuck.
func _into_horse(from: Vector2, to: Vector2, horses: Array) -> bool:
	for h in horses:
		var mid := Vector2(h.position.x, h.position.z)
		var d := Map.direction(h.yaw)
		var room: Vector2 = HORSE_ROOM * float(h.size) / 0.44
		var q := to - mid
		if h.visible and absf(q.dot(d)) < room.y and absf(q.cross(d)) < room.x and q.length() < mid.distance_to(from):
			return true
	return false
