extends Camera3D
## The camera behind the character or the rider (FR-032 AC-7). It never stands inside a building, a tree, a bush or
## the ground: it looks along the line from the one it follows and stays before the first thing in the way.

const FOOT := {"back": 6.0, "up": 2.7, "look": Vector2(1.0, 1.15)}     # look: metres ahead, metres up
const STALL := {"back": 5.4, "up": 1.95, "look": Vector2(1.6, 1.25)}      # low enough to see the horses under the eaves
const RIDE := {"back": 5.7, "up": 2.85, "look": Vector2(3.0, 1.15)}
const NEAREST := 1.5
const STEP := 0.3
const CUT := 8.0               # the one it follows is suddenly elsewhere: do not fly there
const LET_OUT := 4.0           # m/s; how fast it goes back out after something was in the way

var blocked: Callable          # (Vector3) -> bool, set by the world
var ground: Callable           # (Vector2) -> height
var _target := Vector3.INF
var _yaw := 0.0
var _back := 0.0


func _init() -> void:
	name = "FollowCamera"
	fov = 60.0
	near = 0.1
	far = 420.0


func follow(target: Vector3, yaw: float, view: Dictionary, delta: float, cut := false) -> void:
	if cut or _target == Vector3.INF or _target.distance_to(target) > CUT:
		_target = target
		_yaw = yaw
		_back = view["back"]
	else:
		_target = _target.lerp(target, 1.0 - exp(-6.0 * delta))
		_yaw = rad_to_deg(lerp_angle(deg_to_rad(_yaw), deg_to_rad(yaw), 1.0 - exp(-3.0 * delta)))
	var ahead := Vector3(cos(deg_to_rad(_yaw)), 0, -sin(deg_to_rad(_yaw)))
	var from := _target + Vector3(0, 1.3, 0)
	var to: Vector3 = _target - ahead * float(view["back"]) + Vector3(0, view["up"], 0)
	var free := _free_length(from, to) / from.distance_to(to) * float(view["back"])
	_back = minf(free, _back + LET_OUT * delta)
	position = from.lerp(to, clampf(_back / float(view["back"]), 0.05, 1.0))
	position.y = maxf(position.y, float(ground.call(Vector2(position.x, position.z))) + 0.9)
	look_at(_target + ahead * (view["look"] as Vector2).x + Vector3(0, (view["look"] as Vector2).y, 0))


## Stands at a fixed place.
func stand(at: Vector3, look: Vector3) -> void:
	_target = Vector3.INF
	position = at
	look_at(look)


func _free_length(from: Vector3, to: Vector3) -> float:
	var whole := from.distance_to(to)
	var d := NEAREST
	while d < whole:
		d = minf(d + STEP, whole)
		if blocked.call(from.lerp(to, d / whole)):
			return maxf(NEAREST, d - STEP)
	return whole
