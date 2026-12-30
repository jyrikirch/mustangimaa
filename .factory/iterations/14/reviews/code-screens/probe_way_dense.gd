extends SceneTree
# Code review probe (iteration 14): trips by button from every standing place along the whole edge of every solid thing (corners too)
# and from random places, to all four places. Counts stretches that are not clear(), and
# measures the slowest way.

var _done := false
var _w: Node3D
var _solids: Array
var _tried := 0
var _bad := 0
var _slowest := 0.0
var _slow_from := Vector2.ZERO


func _process(_d: float) -> bool:
	if _done:
		return true
	_done = true
	var H = load("res://tests/unit/scene_helpers.gd")
	var World = load("res://src/game/world.gd")
	var c = H.core_with_profile("dense", "3-4")
	_w = World.new()
	root.add_child(_w)
	_solids = _w.solids()
	var seen := {}
	var done := 0
	print("solids: %d" % _solids.size())
	for r: Rect2 in _solids:
		for off in ([] if OS.get_environment("PROBE_RANDOM") != "" else [0.501]):
			var g := r.grow(off)
			var corners := [g.position, Vector2(g.end.x, g.position.y), g.end, Vector2(g.position.x, g.end.y)]
			for i in 4:
				var a: Vector2 = corners[i]
				var b: Vector2 = corners[(i + 1) % 4]
				var n := maxi(1, ceili(a.distance_to(b) / 0.4))
				for k in n:
					var p := a.lerp(b, float(k) / n)
					var key := Vector2i((p * 10.0).round())
					if not seen.has(key) and _w._walker.can_stand(p):
						seen[key] = true
						_try(World, p)
						done += 1
						if done % 250 == 0:
							print("... %d places, %d routes, %d not clear, slowest %.0f ms from %s" % [done, _tried, _bad, _slowest, _slow_from])
	print("edge places: %d routes, %d not clear, slowest %.0f ms from %s" % [_tried, _bad, _slowest, _slow_from])
	_tried = 0
	_bad = 0
	_slowest = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 14
	var area: Rect2 = World.BOUNDS
	while _tried < 4000:
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		if _w._walker.can_stand(p):
			_try(World, p)
	print("random places: %d routes, %d not clear, slowest %.0f ms from %s" % [_tried, _bad, _slowest, _slow_from])
	root.remove_child(_w)
	_w.free()
	quit(0)
	return true


func _try(World, p: Vector2) -> void:
	for to in World.SPOT:
		var t := Time.get_ticks_usec()
		var pts: Array = _w.route(p, to)
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		if ms > _slowest:
			_slowest = ms
			_slow_from = p
		_tried += 1
		for i in pts.size() - 1:
			if not _w._walker.clear(pts[i], pts[i + 1]):
				_bad += 1
				if _bad < 5:
					print("not clear: %s -> %s, %s - %s" % [p, to, pts[i], pts[i + 1]])
				break
