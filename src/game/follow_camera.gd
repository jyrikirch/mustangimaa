extends Camera3D
## The camera behind the character (walk) or the rider (ride), FR-032 AC-7. It never stands inside a building, a tree, a bush, a
## horse or the ground: on a line from close behind the one it follows to where it would like to be, it stays before the first thing
## in the way.

const ViewTurn = preload("res://src/game/view_turn.gd")

## near: the nearest place, and far: the place it would like to have: metres behind, metres up. look: metres ahead, metres up.
const FOOT := {"near": Vector2(0.35, 1.62), "far": Vector2(6.0, 2.7), "look": Vector2(1.0, 1.15)}
const STALL := {"near": Vector2(0.35, 1.62), "far": Vector2(5.4, 1.95), "look": Vector2(1.6, 1.25)}      # low enough to see the horses under the eaves
const RIDE := {"near": Vector2(1.45, 1.69), "far": Vector2(5.7, 2.85), "look": Vector2(3.0, 1.15)}
const RIDE_TURN := 3.0         # how fast the view turns after the horse
const STEP := 0.3
const CUT := 8.0               # the one it follows is suddenly elsewhere: do not fly there
const FOLLOW := 6.0            # the camera follows about 0.8 m behind the steps of a walking character
const FOLLOW_NEAR := 30.0     # and much closer when it is right behind the character, which would leave the picture otherwise
const LET_OUT := 4.0           # m/s; how fast it goes back out after something was in the way

# On foot only.
const LEAVE := 1.5             # metres in which the camera must get clear of a wall or a tree in front of the character
const COME_IN := 9.0           # m/s; how fast it plans to come closer to something that is going to be in the way
const COME_IN_MOST := 14.0     # m/s; how fast it really may, so that it always keeps up with the plan
const SOON := [0.15, 0.3, 0.45, 0.6]      # seconds it looks ahead for that
const CLOSE := 1.5             # metres; from here on inwards it sees wider and looks further down, so the character stays in the picture
const WIDE := 72.0             # degrees from the lower to the upper edge of the picture when it is right behind the character
const USUAL := 60.0
const CHEST := 1.0             # metres up: this part of the character is never below the picture
const EDGE := 3.0              # degrees between it and the edge
const DOWN_MOST := 32.0        # degrees; the horizon stays in the picture
const TILT := 50.0             # degrees a second, at most
const TILT_EASE := 12.0        # and so many for every degree that is missing

var blocked: Callable          # (Vector3) -> bool, set by the world
var ground: Callable           # (Vector2) -> height
var _target := Vector3.INF
var _yaw := 0.0
var _back := 0.0               # metres behind the one it follows
var _down := 0.0               # degrees it looks down, on foot


func _init() -> void:
	name = "FollowCamera"
	fov = USUAL
	near = 0.1
	far = 420.0


## A view between two, part 0 to 1.
static func between(a: Dictionary, b: Dictionary, part: float) -> Dictionary:
	var out := {}
	for k in a:
		out[k] = lerp(a[k], b[k], part)
	return out


## Stands at a fixed place.
func stand(at: Vector3, look: Vector3) -> void:
	_target = Vector3.INF
	fov = USUAL
	position = at
	look_at(look)


## Behind the ridden horse; yaw is where the horse goes.
func ride(horse: Vector3, yaw: float, delta: float, cut: bool) -> void:
	if cut or _elsewhere(horse):
		_target = horse
		_yaw = yaw
		_back = RIDE["far"].x
	else:
		_target = _target.lerp(horse, 1.0 - exp(-FOLLOW * delta))
		_yaw = rad_to_deg(lerp_angle(deg_to_rad(_yaw), deg_to_rad(yaw), 1.0 - exp(-RIDE_TURN * delta)))
	_back = minf(_free(_target, _yaw, RIDE, false), _back + LET_OUT * delta)
	fov = USUAL
	_place(RIDE)


## Behind the walking character, looking to yaw. left: degrees the view is still going to turn. With it the camera looks a moment
## ahead: it begins to come closer before a tree or a wall is in its way, instead of jumping past it.
func walk(who: Vector3, yaw: float, left: float, view: Dictionary, delta: float, cut: bool) -> void:
	cut = cut or _elsewhere(who)
	_yaw = yaw
	if cut:
		_target = who
		_back = _free(who, yaw, view, true)
	else:
		var rate := lerpf(FOLLOW_NEAR, FOLLOW, smoothstep(view["near"].x, CLOSE, _back))
		_target = _target.lerp(who, 1.0 - exp(-rate * delta))
		var free := _free(_target, yaw, view, true)
		var soon := free
		var speed := (who - _target) * rate
		if left != 0.0 or speed.length() > 0.5:
			for t in SOON:
				soon = minf(soon, _free(_target + speed * t, yaw + signf(left) * minf(absf(left), ViewTurn.FASTEST * t), view, true) + COME_IN * t)
		_back = clampf(soon, _back - COME_IN_MOST * delta, _back + LET_OUT * delta)
		if blocked.call(_on_line(_target, yaw, view, _back)):
			_back = minf(free, _back)
	fov = lerpf(WIDE, USUAL, smoothstep(view["near"].x, CLOSE, _back))
	_place(view)
	var ahead := maxf((who - position).dot(_ahead(yaw)), 0.01)
	var chest := rad_to_deg(atan2(position.y - who.y - CHEST, ahead))
	var down := maxf(-rotation_degrees.x, minf(chest - fov / 2.0 + EDGE, DOWN_MOST))
	_down = down if cut else move_toward(_down, down, minf(absf(down - _down) * TILT_EASE, TILT) * delta)
	rotation_degrees.x = -_down


func _elsewhere(target: Vector3) -> bool:
	return _target == Vector3.INF or _target.distance_to(target) > CUT


func _place(view: Dictionary) -> void:
	position = _on_line(_target, _yaw, view, _back)
	position.y = maxf(position.y, float(ground.call(Vector2(position.x, position.z))) + 0.9)
	look_at(_target + _ahead(_yaw) * (view["look"] as Vector2).x + Vector3(0, (view["look"] as Vector2).y, 0))


static func _ahead(yaw: float) -> Vector3:
	return Vector3(cos(deg_to_rad(yaw)), 0, -sin(deg_to_rad(yaw)))


## The place of the camera, `back` metres behind `at`.
static func _on_line(at: Vector3, yaw: float, view: Dictionary, back: float) -> Vector3:
	var a: Vector2 = view["near"]
	var b: Vector2 = view["far"]
	var p := a.lerp(b, clampf((back - a.x) / (b.x - a.x), 0.0, 1.0))
	return at - _ahead(yaw) * p.x + Vector3(0, p.y, 0)


## How many metres behind `at` the camera can be. at_walls: the one it follows may stand right against something.
func _free(at: Vector3, yaw: float, view: Dictionary, at_walls: bool) -> float:
	var nearest: float = view["near"].x
	var farthest: float = view["far"].x
	var back := nearest
	if at_walls:
		# Someone who faces a wall stands within the room the camera keeps from it. A little further back the camera is clear of
		# that; with the wall behind, it is not.
		while blocked.call(_on_line(at, yaw, view, back)):
			back += STEP
			if back > nearest + LEAVE:
				return nearest
	while back < farthest:
		back = minf(back + STEP, farthest)
		if blocked.call(_on_line(at, yaw, view, back)):
			return maxf(nearest, back - STEP)
	return farthest
