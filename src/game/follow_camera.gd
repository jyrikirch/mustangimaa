extends Camera3D
## The camera behind the character or the rider (FR-032 AC-7). It never stands inside a building, a tree, a bush, a horse or
## the ground: it looks along the line from the one it follows and stays before the first thing in the way.

const ViewTurn = preload("res://src/game/view_turn.gd")

## back: metres behind; up: metres up; look: metres ahead, metres up; from: how high the line to the camera begins. On foot that is
## over the head, and it may come as near as that: with a wall right behind the character the camera looks down over its head.
const FOOT := {"back": 6.0, "up": 2.7, "look": Vector2(1.0, 1.15), "from": 2.0, "nearest": 0.0}
const STALL := {"back": 5.4, "up": 1.95, "look": Vector2(1.6, 1.25), "from": 2.0, "nearest": 0.0}      # low enough to see the horses under the eaves
const RIDE := {"back": 5.7, "up": 2.85, "look": Vector2(3.0, 1.15), "from": 1.3, "nearest": 1.5, "lag": 3.0}      # lag: turns after the horse
const STEP := 0.3
const LEAVE := 1.0           # metres in which the camera must get clear of a wall in front of the one it follows
const CUT := 8.0               # the one it follows is suddenly elsewhere: do not fly there
const FOLLOW := 6.0            # the camera follows a walking character about 0.8 m behind its steps
const LET_OUT := 4.0           # m/s; how fast it goes back out after something was in the way
const COME_IN := 9.0           # m/s; how fast it plans to come closer to something that is going to be in the way
const COME_IN_MOST := 14.0     # m/s; how fast it really may, so that it always keeps up with the plan
const SOON := [0.15, 0.3, 0.45, 0.6]      # seconds it looks ahead for that
const HEAD := 1.2              # metres up: this part of the character stays in the picture
const HEAD_LOW := 24.0         # degrees below the middle of the picture, where the edge is at 30
const DOWN_MOST := 75.0      # degrees
const TILT := 50.0             # degrees a second, at most

var blocked: Callable          # (Vector3) -> bool, set by the world
var ground: Callable           # (Vector2) -> height
var _target := Vector3.INF
var _yaw := 0.0
var _back := 0.0
var _down := 0.0               # degrees it looks down, on foot


func _init() -> void:
	name = "FollowCamera"
	fov = 60.0
	near = 0.1
	far = 420.0


## A view between two, part 0 to 1.
static func between(a: Dictionary, b: Dictionary, part: float) -> Dictionary:
	var out := {}
	for k in a:
		out[k] = lerp(a[k], b[k], part)
	return out


## left: degrees the view is still going to turn. It is used to look a moment ahead: the camera begins to come closer before a tree or
## a wall is in its way, instead of jumping past it.
func follow(target: Vector3, yaw: float, view: Dictionary, delta: float, cut := false, left := 0.0) -> void:
	cut = cut or _target == Vector3.INF or _target.distance_to(target) > CUT
	if cut:
		_target = target
		_yaw = yaw
		_back = view["back"]
	else:
		_target = _target.lerp(target, 1.0 - exp(-FOLLOW * delta))
		if view.has("lag"):
			_yaw = rad_to_deg(lerp_angle(deg_to_rad(_yaw), deg_to_rad(yaw), 1.0 - exp(-float(view["lag"]) * delta)))
		else:
			_yaw = yaw
	var free := _free_back(_target, _yaw, view)
	if cut or view.has("lag"):
		_back = minf(free, _back + LET_OUT * delta)
	else:
		var soon := free
		var speed := (target - _target) * FOLLOW
		if left != 0.0 or speed.length() > 0.5:
			for t in SOON:
				soon = minf(soon, _free_back(_target + speed * t, _yaw + signf(left) * minf(absf(left), ViewTurn.FASTEST * t), view) + COME_IN * t)
		_back = clampf(soon, _back - COME_IN_MOST * delta, _back + LET_OUT * delta)
		if blocked.call(_on_line(_back, view)):
			_back = minf(free, _back)
	position = _on_line(_back, view)
	position.y = maxf(position.y, float(ground.call(Vector2(position.x, position.z))) + 0.9)
	look_at(_target + _ahead(_yaw) * (view["look"] as Vector2).x + Vector3(0, (view["look"] as Vector2).y, 0))
	if not view.has("lag"):
		# From close by it looks down further, so the character stays in the picture; and it tilts slowly, so the horizon stays calm.
		var head := rad_to_deg(atan2(position.y - target.y - HEAD, maxf((target - position).dot(_ahead(_yaw)), 0.0)))
		var down := clampf(head - HEAD_LOW, -rotation_degrees.x, DOWN_MOST)
		_down = down if cut else move_toward(_down, down, minf(absf(down - _down) * FOLLOW, TILT) * delta)
		rotation_degrees.x = -_down


## The place of the camera so far back.
func _on_line(back: float, view: Dictionary) -> Vector3:
	var line := _line(_target, _yaw, view)
	return line[0].lerp(line[1], clampf(back / float(view["back"]), 0.0, 1.0))


static func _ahead(yaw: float) -> Vector3:
	return Vector3(cos(deg_to_rad(yaw)), 0, -sin(deg_to_rad(yaw)))


## From over the one at `at` to where the camera would like to be.
static func _line(at: Vector3, yaw: float, view: Dictionary) -> Array[Vector3]:
	return [at + Vector3(0, view["from"], 0), at - _ahead(yaw) * float(view["back"]) + Vector3(0, view["up"], 0)]


## How far back the camera can be on that line.
func _free_back(at: Vector3, yaw: float, view: Dictionary) -> float:
	var line := _line(at, yaw, view)
	return _free_length(line[0], line[1], view["nearest"]) / line[0].distance_to(line[1]) * float(view["back"])


## Stands at a fixed place.
func stand(at: Vector3, look: Vector3) -> void:
	_target = Vector3.INF
	position = at
	look_at(look)


func _free_length(from: Vector3, to: Vector3, nearest: float) -> float:
	var whole := from.distance_to(to)
	var d := nearest
	if nearest < LEAVE:
		# Someone who faces a wall stands within the room the camera keeps from it. A little further back the camera is clear of
		# that; with the wall behind, it is not.
		while d < LEAVE and blocked.call(from.lerp(to, d / whole)):
			d += STEP
		if d >= LEAVE:
			return nearest
	while d < whole:
		d = minf(d + STEP, whole)
		if blocked.call(from.lerp(to, d / whole)):
			return maxf(nearest, d - STEP)
	return whole
