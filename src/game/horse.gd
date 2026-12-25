extends Node3D
## One horse or pony (FR-030): the skeleton model, its coat and what it does. The world tells it where it stands, how
## fast it moves and what it should show; update() then poses the skeleton. Legs follow the ground that is covered.

const Catalog = preload("res://src/core/catalog.gd")
const Clips = preload("res://src/game/horse_clips.gd")
const Hair = preload("res://src/game/horse_hair.gd")
const Poser = preload("res://src/game/poser.gd")
const MODEL := "res://assets/models/loomad/Horse.gltf"

const SIZE := {"horse": 0.44, "pony": 0.33}
const GAIT_CLIP := {"walk": "Walk", "trot": "Trot", "canter": "Gallop"}
## Metres a horse of size 0.44 covers in one stride, so that a hoof on the ground stays where it is.
const STRIDE := {"Walk": 1.13, "Trot": 1.75, "Gallop": 2.64}
const HOOVES := ["FF.L", "FF.R", "FFB.L", "FFB.R"]
const NECK := ["Neck1", "Neck2", "Neck3", "Head"]
const FADE := 0.28
const LOOK_MAX := 78.0
const LOOK_SECONDS := 5.0
const HAPPY_SECONDS := 1.6

static var _library: AnimationLibrary      # shared by all horses, with the clips made here
static var _soles := {}                    # hoof bone -> its lowest points, relative to the bone

var type := "horse"
var size := 0.44
var yaw := 0.0
var speed := 0.0              # m/s along the ground, set by the world
var gait := "halt"
var lying := false
var jump_phase := -1.0        # 0..1 through the jump clip, below 0 when not jumping
var lift := 0.0               # extra height in a jump
var model: Node3D
var skeleton: Skeleton3D
var mesh: MeshInstance3D
var _poser: Poser
var _coat := ""
var _action := ""             # Eating or Idle_Headlow while it lasts
var _happy := 0.0
var _look_left := 0.0
var _look_at := Vector3.ZERO
var _look := 0.0              # degrees the head is turned to the left now
var _lie_phase := 0.0


static func clear() -> void:
	_library = null
	_soles.clear()


func setup(horse_type: String) -> void:
	type = horse_type
	size = SIZE[type]
	model = load(MODEL).instantiate()
	model.scale = Vector3.ONE * size
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	mesh = model.find_children("*", "MeshInstance3D", true, false)[0]


func _ready() -> void:
	var ap: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	if _library == null:
		_library = ap.get_animation_library(&"").duplicate()
		Clips.add_to(skeleton, _library)
		_find_soles()
	ap.free()      # the poser plays the clips, on the game's own clock
	Hair.grow(skeleton, mesh)
	_poser = Poser.new(skeleton, _library)
	_poser.play(_idle())
	if type == "pony":
		_poser.set_phase(0.4)    # the two do not breathe in step
	_poser.apply()


func _idle() -> String:
	return "Idle" if type == "horse" else "Idle_2"


func _find_soles() -> void:
	for h in HOOVES:
		var b := skeleton.find_bone(h)
		var inv := skeleton.get_bone_global_rest(b).affine_inverse()
		var pts := []
		for s in mesh.mesh.get_surface_count():
			var a: Array = mesh.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var per: int = a[Mesh.ARRAY_BONES].size() / v.size()
			for i in v.size():
				if v[i].y < 0.03 and mesh.skin.get_bind_name(a[Mesh.ARRAY_BONES][i * per]) == h:
					var p := (inv * v[i]).snappedf(0.02)
					if not pts.has(p):
						pts.append(p)
		_soles[h] = pts


## World place of a bone, from its pose (a BoneAttachment3D would lag one frame).
func bone(name: String) -> Transform3D:
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(name))


func set_coat(id: String) -> void:
	if id == _coat:
		return
	_coat = id
	var body: Color = Catalog.COAT_RGB.get(id, Color.SADDLE_BROWN)
	var hair: Color = Catalog.HAIR_RGB.get(id, Color.BLACK)
	for s in mesh.mesh.get_surface_count():
		var m := StandardMaterial3D.new()
		m.roughness = 0.62
		m.metallic_specular = 0.32
		match mesh.mesh.surface_get_material(s).resource_name:
			"Main":
				m.albedo_color = body
				m.rim_enabled = true
				m.rim = 0.3
				m.rim_tint = 0.7
			"Main_Dark":
				m.albedo_color = body.lerp(hair, 0.35) if id != "chestnut" else body.darkened(0.25)
			"Main_Light":
				m.albedo_color = body.lightened(0.06)
			"Hair":
				m.albedo_color = hair
			"Hooves":
				m.albedo_color = Color(0.13, 0.11, 0.09)
			"Muzzle":
				m.albedo_color = body.darkened(0.6) if id != "white" else Color(0.45, 0.37, 0.34)
			"Eye_White":
				m.albedo_color = Color(0.09, 0.055, 0.035)
				m.roughness = 0.1
			"Eye_Black":
				m.albedo_color = Color(0.01, 0.01, 0.01)
				m.roughness = 0.05
		mesh.set_surface_override_material(s, m)
	Hair.paint(skeleton, hair)


# ---------------------------------------------------------------- what the horse shows

func eat() -> void:
	_action = "Eating"
	_poser.play(_action, 0.5, 0.06)


func be_content() -> void:
	_action = "Idle_Headlow"
	_poser.play(_action, 0.5, 0.04)


func be_happy() -> void:
	_happy = HAPPY_SECONDS


func look_at_place(p: Vector3) -> void:
	_look_at = p
	_look_left = LOOK_SECONDS


## Poses the horse for this moment. Position, yaw, speed, gait and the jump are set before.
func update(delta: float) -> void:
	rotation = Vector3(0, deg_to_rad(yaw + 90.0), 0)
	if delta <= 0.0:
		return      # a paused game: the horse keeps its pose
	var clip := _wanted()
	if jump_phase >= 0.0:
		_poser.play(clip, 0.1, jump_phase)
		_poser.advance(delta, 0.0)
		_poser.set_phase(jump_phase)
	elif clip == "LieDown":
		_poser.play(clip, 0.35)
		_lie_phase = clampf(_lie_phase + (delta if lying else -delta) / Clips.LIE_SECONDS, 0.0, 1.0)
		_poser.advance(delta, 0.0)
		_poser.set_phase(minf(_lie_phase, 0.9999))
	else:
		_poser.play(clip, FADE)
		var cycles := delta / _poser.length(clip)
		if STRIDE.has(clip):
			cycles = speed * delta / (float(STRIDE[clip]) * size / 0.44)
		elif clip == "Idle_Headlow":
			cycles *= 0.8
		_poser.advance(delta, cycles)
		if clip == _action and _poser.phase > 0.95:
			_action = ""
	_poser.apply()
	_head(delta)
	_stand_on_ground()


func _wanted() -> String:
	if jump_phase >= 0.0:
		return "Gallop_Jump"
	if (lying or _lie_phase > 0.0) and speed < 0.1:      # led by hand it walks, and lies down where it stops
		return "LieDown"
	_lie_phase = 0.0
	if walks():
		_action = ""
		return GAIT_CLIP[gait]
	return _action if _action != "" else _idle()


## Whether its legs move over the ground (in a jump they do not touch it).
func walks() -> bool:
	return speed > 0.15 and GAIT_CLIP.has(gait) and jump_phase < 0.0


## Turns the head to what the horse wants, lowers it in contentment and tosses it for joy.
func _head(delta: float) -> void:
	_look_left = maxf(0.0, _look_left - delta)
	var want := 0.0
	if _look_left > 0.0 and speed < 0.2 and not lying:
		var d := global_transform.affine_inverse() * _look_at
		want = clampf(rad_to_deg(atan2(d.x, d.z)), -LOOK_MAX, LOOK_MAX)
	_look = move_toward(_look, want, 110.0 * delta)
	_happy = maxf(0.0, _happy - delta)
	var nod := 0.0
	if _happy > 0.0:
		nod = -22.0 * absf(sin(_happy / HAPPY_SECONDS * PI * 3.0))
	if _action == "Idle_Headlow":
		nod = 22.0 * sin(PI * clampf(_poser.phase * 1.05, 0.0, 1.0))
	if absf(_look) < 0.01 and absf(nod) < 0.01:
		return
	var q := Quaternion(Vector3.UP, deg_to_rad(_look / 4.0))
	for b in NECK:
		var i := skeleton.find_bone(b)
		Poser.turn(skeleton, i, q)
		if b != "Head":
			var side := Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(_look))
			Poser.turn(skeleton, i, Quaternion(side, deg_to_rad(nod / 3.0)))


## No hoof goes into the ground, also where the bought clips dip a little at take-off and landing.
func _stand_on_ground() -> void:
	var low := INF
	for h in HOOVES:
		var g := skeleton.get_bone_global_pose(skeleton.find_bone(h))
		for p: Vector3 in _soles[h]:
			low = minf(low, (g * p).y)
	model.position.y = lift + maxf(0.0, -(low * size + lift))
