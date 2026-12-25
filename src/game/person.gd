extends Node3D
## The player's character (FR-031): one human model, used on foot and in the saddle, with the skin and hair of the
## face the child chose. Like the horse it is posed only by the game's own clock.

const Catalog = preload("res://src/core/catalog.gd")
const Materials = preload("res://src/game/materials.gd")
const Poser = preload("res://src/game/poser.gd")
const MODEL := "res://assets/models/tegelased/Casual.gltf"
const SIZE := 0.78                 # the adult model as a child of 1.4 m (requirement A-06)

## The tones of the face pictures (assets/ui/faces), a little softer than the flat drawing so they suit sunlight.
const SKIN := {"light": Color(0.91, 0.75, 0.64), "medium": Color(0.80, 0.59, 0.38), "dark": Color(0.45, 0.27, 0.16)}
const HAIR := {"blond": Color(0.80, 0.64, 0.42), "brown": Color(0.45, 0.27, 0.09), "red": Color(0.68, 0.24, 0.16),
	"black": Color(0.095, 0.09, 0.09), "curly": Color(0.27, 0.165, 0.08)}
const STREAKS := 0.805             # mean brightness of the hair picture
const CLOTHES := {"White": Color(0.86, 0.87, 0.90), "Orange": Color(0.62, 0.45, 0.28), "Grey": Color(0.16, 0.12, 0.10)}

## Metres on the ground in one cycle of the clip, at this size.
const STRIDE := {"Walk": 1.38, "Run": 1.90}
const RUN_FROM := 2.3              # m/s; faster than this is a jog
const PACE_MAX := 2.1              # the legs never go faster than this many times the clip
const FEET := ["Foot.L", "Foot.R"]
const SIDES := [["L", 1.0], ["R", -1.0]]
const FOLD_LEAN := 34.0            # degrees the back leans forward over an obstacle

var skeleton: Skeleton3D
var speed := 0.0
var brushing := false
var _model: Node3D
var _poser: Poser
var _face := ""
var _soles := {}
var _helmet: Node3D
var _upright := {}                 # bone -> its turn in the usual seat


func _init() -> void:
	_model = load(MODEL).instantiate()
	_model.scale = Vector3.ONE * SIZE
	add_child(_model)
	skeleton = _model.find_children("*", "Skeleton3D", true, false)[0]


func _ready() -> void:
	var ap: AnimationPlayer = _model.find_children("*", "AnimationPlayer", true, false)[0]
	_poser = Poser.new(skeleton, ap.get_animation_library(&""))
	ap.free()
	for f in FEET:
		_soles[f] = _lowest_points(f)
	_poser.play("Idle_Neutral")
	_poser.apply()


func _meshes() -> Array:
	return skeleton.get_children().filter(func(n): return n is MeshInstance3D)


func _lowest_points(foot: String) -> Array:
	var inv := skeleton.get_bone_global_rest(skeleton.find_bone(foot)).affine_inverse()
	var out := []
	for mi: MeshInstance3D in _meshes():
		for s in mi.mesh.get_surface_count():
			var a: Array = mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var per: int = a[Mesh.ARRAY_BONES].size() / v.size()
			for i in v.size():
				if v[i].y < 0.02 and mi.skin.get_bind_name(a[Mesh.ARRAY_BONES][i * per]) == foot:
					var p := (inv * v[i]).snappedf(0.01)
					if not out.has(p):
						out.append(p)
	return out


func set_face(face_id: String) -> void:
	if face_id == _face:
		return
	_face = face_id
	var face: Dictionary = Catalog.FACES[0]
	for f in Catalog.FACES:
		if f["id"] == face_id:
			face = f
	for mi: MeshInstance3D in _meshes():
		for s in mi.mesh.get_surface_count():
			var part: String = mi.mesh.surface_get_material(s).resource_name
			var m := StandardMaterial3D.new()
			m.roughness = 0.85
			m.metallic_specular = 0.2
			match part:
				"Skin":
					m.albedo_color = SKIN[face["skin"]]
					m.roughness = 0.6
				"Hair_Blond":      # strands: a streaked picture over the colour, which is made lighter to keep the tone
					m.albedo_color = (HAIR[face["hair"]] as Color) / STREAKS
					m.albedo_texture = Materials.texture("hair")
					m.uv1_triplanar = true
					m.uv1_scale = Vector3(5.0, 0.6, 5.0)
					m.roughness = 1.0
					m.metallic_specular = 0.05
				"Hair_Brown":
					m.albedo_color = (HAIR[face["hair"]] as Color).darkened(0.35)
				"Brown":
					m.albedo_color = Color(0.10, 0.07, 0.05)
				_:
					m.albedo_color = CLOTHES.get(part, Color.WHITE)
			mi.set_surface_override_material(s, m)


func bone(name: String) -> Transform3D:
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(name))


# ---------------------------------------------------------------- on foot

func turn_to(yaw: float) -> void:
	rotation = Vector3(0, deg_to_rad(yaw + 90.0), 0)


func update(delta: float) -> void:
	var clip := "Idle_Neutral"
	if speed > RUN_FROM:
		clip = "Run"
	elif speed > 0.2:
		clip = "Walk"
	elif brushing:
		clip = "Interact"
	_poser.play(clip, 0.2)
	var cycles := delta / _poser.length(clip)
	if STRIDE.has(clip):
		cycles = minf(speed * delta / float(STRIDE[clip]), PACE_MAX * cycles)
	_poser.advance(delta, cycles)
	_poser.apply()
	var low := INF
	for f in FEET:
		var g := skeleton.get_bone_global_pose(skeleton.find_bone(f))
		for p: Vector3 in _soles[f]:
			low = minf(low, (g * p).y)
	# On foot one sole is always on the ground; in a jog both may leave it for a moment.
	_model.position.y = maxf(0.0, -low * SIZE) if clip == "Run" else -low * SIZE


# ---------------------------------------------------------------- in the saddle

## The riding position: legs around a horse of this size, back straight, arms ready to be led by hold().
func sit(horse_size: float) -> void:
	_poser.advance(0.0, 0.0)
	_poser.set_phase(0.0)
	_poser.apply()
	var k := horse_size / 0.44
	Poser.aim(skeleton, _b("Abdomen"), _b("Chest"), Vector3(0, 1, 0.10))
	Poser.aim(skeleton, _b("Neck"), _b("Head"), Vector3(0, 1, 0.12))
	for s in SIDES:
		var thigh := Vector3(lerpf(0.34, 0.60, clampf((k - 0.75) * 4.0, 0.0, 1.0)) * s[1], -0.62, 0.70)
		Poser.aim(skeleton, _b("UpperLeg." + s[0]), _b("LowerLeg." + s[0]), thigh)
		_lower_leg(s[0], Vector3(0.06 * s[1], -1.0, -0.26).normalized())
		_close_hand(s[0], s[1])
	for b in ["Abdomen", "Neck"]:
		_upright[_b(b)] = skeleton.get_bone_pose_rotation(_b(b))


## Folds the back forward from the waist for a jump (FR-031 AC-7): part 0 is the usual seat, 1 puts the line from hips to
## neck at FOLD_LEAN from the vertical, whatever the horse does. The legs stay as they are and the eyes look ahead.
func fold(part: float, ahead: Vector3) -> void:
	for b in _upright:
		skeleton.set_bone_pose_rotation(b, _upright[b])
	if part <= 0.0:
		return
	var usual := _back_lean(ahead)
	var want := lerpf(usual, FOLD_LEAN, part)
	var turned := 0.0
	for i in 3:      # the waist is above the hips, so the first turn falls a little short
		var more := want - _back_lean(ahead)
		turned += more
		_turn_forward("Abdomen", more, ahead)
	_turn_forward("Neck", -0.6 * turned, ahead)


## Degrees the line from the hips to the neck leans towards ahead.
func _back_lean(ahead: Vector3) -> float:
	var v := bone("Neck").origin - bone("Hips").origin
	return rad_to_deg(atan2(v.dot(ahead), v.y))


func _turn_forward(name: String, degrees: float, ahead: Vector3) -> void:
	var axis := skeleton.global_basis.orthonormalized().inverse() * Vector3.UP.cross(ahead)
	Poser.turn(skeleton, _b(name), Quaternion(axis.normalized(), deg_to_rad(degrees)))


## Bends the fingers around the rein. The arms still hang down here, with the palms towards the body.
func _close_hand(side: String, out: float) -> void:
	for f in ["Index", "Middle", "Ring", "Pinky"]:
		var dirs := [Vector3(-0.75 * out, -0.65, 0), Vector3(-0.85 * out, 0.45, 0), Vector3(0.1 * out, 1.0, 0)]
		for k in 3:
			Poser.aim(skeleton, _b("%s%d.%s" % [f, k + 1, side]), _b("%s%d.%s" % [f, k + 2, side]), dirs[k])


func _b(name: String) -> int:
	return skeleton.find_bone(name)


## The foot bones hang from the model's root, so each foot is put at the end of its lower leg.
func _lower_leg(side: String, dir: Vector3) -> void:
	var lower := _b("LowerLeg." + side)
	var foot := _b("Foot." + side)
	var far := skeleton.get_bone_global_rest(lower).origin.distance_to(skeleton.get_bone_global_rest(foot).origin)
	var g := skeleton.get_bone_global_pose(lower)
	Poser.turn(skeleton, lower, Quaternion(g.basis.y.normalized(), dir))
	Poser.place(skeleton, foot, g.origin + dir * far)
	# The foot points forward with the heel a little down.
	var rest := skeleton.get_bone_global_rest(foot).basis.get_rotation_quaternion()
	var now := skeleton.get_bone_global_pose(foot).basis.get_rotation_quaternion()
	var ahead := rest * Vector3.UP
	ahead.y = 0.0
	var want := Quaternion(ahead.normalized(), Vector3(0.12 if side == "L" else -0.12, 0.16, 1.0).normalized()) * rest
	Poser.turn(skeleton, foot, want * now.inverse())


## Leads a wrist to a world place; the elbow points down and a little out.
func hold(side: String, world: Vector3) -> void:
	var out := 1.0 if side == "L" else -1.0
	var upper := _b("UpperArm." + side)
	var lower := _b("LowerArm." + side)
	var wrist := _b("Wrist." + side)
	var l := Vector2(skeleton.get_bone_global_rest(upper).origin.distance_to(skeleton.get_bone_global_rest(lower).origin),
		skeleton.get_bone_global_rest(lower).origin.distance_to(skeleton.get_bone_global_rest(wrist).origin))
	Poser.bend(skeleton, upper, lower, l, skeleton.global_transform.affine_inverse() * world, Vector3(0.35 * out, -1.0, -0.35))
	var along := skeleton.get_bone_global_pose(wrist).basis.y.normalized()
	Poser.turn(skeleton, wrist, Quaternion(along, Vector3(-0.18 * out, -0.10, 1.0).normalized()))


## The riding helmet: shell and brim on the head bone.
func helmet() -> Node3D:
	if _helmet != null:
		return _helmet
	_helmet = Node3D.new()
	_helmet.name = "Helmet"
	skeleton.add_child(_helmet)
	var shell := StandardMaterial3D.new()
	shell.albedo_color = Color(0.035, 0.045, 0.085)
	shell.roughness = 0.35
	var dome := SphereMesh.new()
	dome.radius = 0.165
	dome.height = 0.175
	dome.is_hemisphere = true
	_part(dome, shell, Vector3(0, 0.165, 0.02), Vector3.ZERO, Vector3(0.98, 1.0, 1.12))
	var brim := CylinderMesh.new()
	brim.top_radius = 0.165
	brim.bottom_radius = 0.17
	brim.height = 0.018
	_part(brim, shell, Vector3(0, 0.168, 0.065), Vector3(8, 0, 0), Vector3(0.95, 1.0, 1.2))
	place_helmet()
	return _helmet


func _part(mesh: Mesh, m: Material, at: Vector3, turned: Vector3, scaled: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = at
	mi.rotation_degrees = turned
	mi.scale = scaled
	_helmet.add_child(mi)


func place_helmet() -> void:
	_helmet.transform = skeleton.get_bone_global_pose(_b("Head"))
