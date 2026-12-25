extends RefCounted
## The two movements the horse model does not have (requirement A-06), made with its own skeleton: the trot and lying
## down. The hooves are led along a path and the legs bent after them. Numbers are in the model's units (1 = 0.44 m).

const Poser = preload("res://src/game/poser.gd")

const TROT_SECONDS := 0.5
const TROT_KEYS := 20
const TROT_STANCE := 0.34      # part of a stride a hoof is on the ground
const TROT_SWEEP := 1.35       # length of ground a standing hoof passes under the body
const LIE_SECONDS := 2.0
const LIE_KEYS := 16
const BELLY := 2.0             # height of the belly of the standing horse

const FRONT := {"upper": "FrontUpperLeg.", "lower": "FrontLowerLeg.", "ankle": "IKFrontLeg."}
const HIND := {"upper": "BackLeg.", "mid": "BackUpperLeg.", "lower": "BackLowerLeg.", "ankle": "IKBackLeg."}

var _s: Skeleton3D
var _body: int
var _rest := {}                # bone name -> rest pose in the skeleton


## Adds the clips "Trot" and "LieDown" to the library. The skeleton must be in the tree.
static func add_to(s: Skeleton3D, library: AnimationLibrary) -> void:
	new(s)._make(library)


func _init(s: Skeleton3D) -> void:
	_s = s
	_body = s.find_bone("Body")
	for b in s.get_bone_count():
		_rest[s.get_bone_name(b)] = s.get_bone_global_rest(b)


func _make(library: AnimationLibrary) -> void:
	library.add_animation("Trot", _bake(TROT_SECONDS, TROT_KEYS, _trot, true))
	library.add_animation("LieDown", _bake(LIE_SECONDS, LIE_KEYS, _lie, false))
	_s.reset_bone_poses()


func _bake(seconds: float, keys: int, pose: Callable, loop: bool) -> Animation:
	var a := Animation.new()
	a.length = seconds
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	for b in _s.get_bone_count():
		for type in [Animation.TYPE_ROTATION_3D, Animation.TYPE_POSITION_3D]:
			a.track_set_path(a.add_track(type), NodePath("Skeleton3D:" + _s.get_bone_name(b)))
	for k in keys + 1:
		var f := float(k) / keys
		_s.reset_bone_poses()
		pose.call(f)
		for b in _s.get_bone_count():
			a.rotation_track_insert_key(b * 2, f * seconds, _s.get_bone_pose_rotation(b))
			a.position_track_insert_key(b * 2 + 1, f * seconds, _s.get_bone_pose_position(b))
	return a


func _at(name: String) -> Vector3:
	return _rest[name].origin


func _nod(bones: Array, degrees: float) -> void:
	for b in bones:
		Poser.turn(_s, _s.find_bone(b), Quaternion(Vector3.RIGHT, deg_to_rad(degrees / bones.size())))


## Two beats: left fore with right hind, then right fore with left hind; between them the horse floats.
func _trot(f: float) -> void:
	var beat := cos(4.0 * PI * (f - TROT_STANCE / 2.0))
	_s.set_bone_pose_position(_body, _at("Body") + Vector3(0, -0.075 - 0.06 * beat, 0))
	_nod(["Neck1", "Neck2", "Neck3"], -4.0 + 2.0 * beat)
	_nod(["Tail1", "Tail2"], 20.0 - 5.0 * beat)
	for t in 5:
		Poser.turn(_s, _s.find_bone("Tail%d" % (t + 3)), Quaternion(Vector3.UP, 0.05 * sin(TAU * f - t * 0.7)))
	for leg in [["L", 0.0, FRONT], ["R", 0.0, HIND], ["R", 0.5, FRONT], ["L", 0.5, HIND]]:
		_trot_leg(leg[0], fposmod(f + leg[1], 1.0), leg[2])


func _trot_leg(side: String, p: float, kind: Dictionary) -> void:
	var front: bool = kind == FRONT
	var rest := _at(kind["ankle"] + side)
	var z := rest.z + (0.04 if front else 0.10)
	var y := rest.y
	var flex := 0.0            # degrees the hoof is folded back
	var fold := 0.0            # degrees the hind cannon is folded back
	if p < TROT_STANCE:
		var u := p / TROT_STANCE
		z += TROT_SWEEP * (0.5 - u)
		y -= 0.05 * sin(PI * u)
		flex = -10.0 * sin(PI * u) + 22.0 * smoothstep(0.75, 1.0, u)
		fold = lerpf(-14.0, 16.0, u)
	else:
		var u := (p - TROT_STANCE) / (1.0 - TROT_STANCE)
		z += TROT_SWEEP * (smoothstep(0.0, 0.92, u) - 0.5)
		y += (0.72 if front else 0.50) * pow(sin(PI * minf(u * 1.08, 1.0)), 1.2)
		flex = (78.0 if front else 52.0) * sin(PI * clampf(u * 1.15 + 0.08, 0.0, 1.0))
		fold = lerpf(16.0, -14.0, u) + 40.0 * sin(PI * minf(u * 1.1, 1.0))
	_leg(side, kind, Vector3(rest.x, y, z), flex, Vector3(0, -cos(deg_to_rad(fold)), -sin(deg_to_rad(fold))))


## Puts one hoof with its ankle at a place and bends the leg after it. cannon: direction of the lowest hind bone.
func _leg(side: String, kind: Dictionary, ankle: Vector3, flex: float, cannon: Vector3, spread := 0.0) -> void:
	var a := _s.find_bone(kind["ankle"] + side)
	var out := 1.0 if side == "L" else -1.0
	_s.set_bone_pose_position(a, ankle)
	_s.set_bone_pose_rotation(a, Quaternion(Vector3.RIGHT, deg_to_rad(flex)) * _rest[kind["ankle"] + side].basis.get_rotation_quaternion())
	var upper := _s.find_bone(kind["upper"] + side)
	var lower := _s.find_bone(kind["lower"] + side)
	if kind == FRONT:
		var l := Vector2(_far(kind["upper"], kind["lower"], side), _far(kind["lower"], kind["ankle"], side))
		Poser.bend(_s, upper, lower, l, ankle, Vector3(out * spread, 0, 1))
		return
	var mid := _s.find_bone(kind["mid"] + side)
	var hock := ankle - cannon.normalized() * _far(kind["lower"], kind["ankle"], side)
	Poser.bend(_s, upper, mid, Vector2(_far(kind["upper"], kind["mid"], side), _far(kind["mid"], kind["lower"], side)),
		hock, Vector3(out * spread, 0, 1))
	var from := _s.get_bone_global_pose(lower)
	Poser.turn(_s, lower, Quaternion(from.basis.y.normalized(), (ankle - from.origin).normalized()))


func _far(a: String, b: String, side: String) -> float:
	return _at(a + side).distance_to(_at(b + side))


## From standing (0) to lying on the belly with folded legs (1): first the knees, then the hindquarters.
func _lie(f: float) -> void:
	var fore := smoothstep(0.05, 0.75, f)
	var hind := smoothstep(0.30, 1.0, f)
	var drop := BELLY - 0.10
	var pitch := atan2((fore - hind) * drop, 3.2)
	_s.set_bone_pose_position(_body, _at("Body") + Vector3(0, -drop * (fore + hind) / 2.0, 0))
	# The back bone turns the whole trunk; its own height is kept, so the belly comes down evenly.
	Poser.turn(_s, _s.find_bone("Back"), Quaternion(Vector3.RIGHT, pitch))
	var back := _s.find_bone("Back")
	Poser.place(_s, back, Vector3(0, _at("Back").y - drop * hind, _at("Back").z))
	_nod(["Neck1", "Neck2", "Neck3"], 26.0 * f)
	_nod(["Head"], -10.0 * f)
	_nod(["Tail2", "Tail3", "Tail4"], 38.0 * f)
	for side in ["L", "R"]:
		var out := 1.0 if side == "L" else -1.0
		var late := 0.0 if side == "L" else 0.06
		var a := smoothstep(0.02 + late, 0.66 + late, f)
		var rest := _at("IKFrontLeg." + side)
		var ankle := rest.lerp(Vector3(out * 0.52, 0.27, 1.75), a) + Vector3(0, 0.22 * sin(PI * a), 0)
		_leg(side, FRONT, ankle, 112.0 * a, Vector3.DOWN, 0.25 * a)
		a = smoothstep(0.28 + late, 0.92 + late, f)
		rest = _at("IKBackLeg." + side)
		# Seen from above both hind legs lie against the belly (FR-030 AC-8).
		ankle = rest.lerp(Vector3(out * 0.46, 0.17, -0.40), a)
		_leg(side, HIND, ankle, -66.0 * a, Vector3.DOWN.lerp(Vector3(0, -0.04, 1.0), a), 0.16 * a)
