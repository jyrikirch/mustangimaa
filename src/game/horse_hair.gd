extends RefCounted
## Locks for the mane and the tail. The model has only a smooth strip and a smooth club; flat pointed locks laid over
## them give an uneven edge and depth. They hang on the model's own neck and tail bones. Units of the model.

const Materials = preload("res://src/game/materials.gd")
const NODE := "Locks"
const MANE_BONES := ["Neck1", "Neck2", "Neck3", "Head"]
const TAIL_BONES := ["Tail1", "Tail2", "Tail3", "Tail4", "Tail5", "Tail6", "Tail7"]
const MANE_LOCKS := 64
const TAIL_LOCKS := 18
const STEPS := 6

static var _mesh: ArrayMesh      # the same for every horse
static var _skin: Skin

var _s: Skeleton3D
var _faces: PackedVector3Array
var _pts := PackedVector3Array()
var _normals := PackedVector3Array()
var _uvs := PackedVector2Array()
var _bones := PackedInt32Array()
var _weights := PackedFloat32Array()
var _index := PackedInt32Array()
var _rng := RandomNumberGenerator.new()


static func clear() -> void:
	_mesh = null
	_skin = null


static func grow(skeleton: Skeleton3D, horse: MeshInstance3D) -> void:
	if _mesh == null:
		new()._make(skeleton, horse.mesh)
	var mi := MeshInstance3D.new()
	mi.name = NODE
	mi.mesh = _mesh
	mi.skin = _skin
	skeleton.add_child(mi)
	mi.skeleton = NodePath("..")


static func paint(skeleton: Skeleton3D, color: Color) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = color.lightened(0.03)
	m.albedo_texture = Materials.texture("hair")
	m.roughness = 0.8
	m.metallic_specular = 0.12
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	skeleton.get_node(NODE).material_override = m


func _make(skeleton: Skeleton3D, mesh: Mesh) -> void:
	_s = skeleton
	_faces = mesh.get_faces()
	_rng.seed = 5
	_skin = Skin.new()
	for b in _s.get_bone_count():
		_skin.add_named_bind(_s.get_bone_name(b), _s.get_bone_global_rest(b).affine_inverse())
	for i in MANE_LOCKS:
		_mane_lock(lerpf(0.10, 0.97, float(i) / (MANE_LOCKS - 1)), 1.0 if i % 4 == 3 else -1.0)
	for i in 5:
		_forelock(i - 2)
	for i in TAIL_LOCKS:
		_tail_lock(TAU * i / TAIL_LOCKS)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _pts
	a[Mesh.ARRAY_NORMAL] = _normals
	a[Mesh.ARRAY_TEX_UV] = _uvs
	a[Mesh.ARRAY_BONES] = _bones
	a[Mesh.ARRAY_WEIGHTS] = _weights
	a[Mesh.ARRAY_INDEX] = _index
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)


func _at(bone: String) -> Vector3:
	return _s.get_bone_global_rest(_s.find_bone(bone)).origin


## Distance from a point inside the horse to its skin in a direction.
func _skin_at(o: Vector3, d: Vector3) -> float:
	var best := 0.0
	for i in range(0, _faces.size(), 3):
		if absf(_faces[i].z - o.z) > 0.9:
			continue
		var hit = Geometry3D.ray_intersects_triangle(o, d, _faces[i], _faces[i + 1], _faces[i + 2])
		if hit != null:
			best = maxf(best, o.distance_to(hit))
	return best


## A lock from the crest of the neck down one side; most fall to the right, some to the left.
func _mane_lock(t: float, side: float) -> void:
	var low := _at("Neck1") + Vector3(0, -0.10, -0.12)
	var high := _at("Head") + Vector3(0, 0.02, -0.02)
	var axis := (high - low).normalized()
	var up := Vector3(0, axis.z, -axis.y)
	var reach := _rng.randf_range(50.0, 88.0) * (1.0 if side < 0.0 else 0.55) * lerpf(0.75, 1.0, minf(t * 3.0, 1.0))
	var width := _rng.randf_range(0.055, 0.095)
	var slip := _rng.randf_range(0.05, 0.17)      # the lock hangs down, not straight around the neck
	var high_ := _rng.randf_range(0.012, 0.045)   # some lie on top of others
	var middle := []
	for k in STEPS:
		var f := float(k) / (STEPS - 1)
		var o := low.lerp(high, clampf(t - slip * f * f, 0.0, 1.0))
		var ang := deg_to_rad(lerpf(-12.0, reach, f))
		var d := up * cos(ang) + Vector3(side * sin(ang), 0, 0)
		var r := _skin_at(o, d)
		if r <= 0.0:
			r = 0.35
		middle.append([o + d * (r + high_ + 0.03 * sin(PI * f)), d])
	_strip(middle, axis, width, MANE_BONES)


## A lock from between the ears down the forehead; i counts from the middle to both sides.
func _forelock(i: int) -> void:
	var along := _s.get_bone_global_rest(_s.find_bone("Head")).basis.y.normalized()
	var d := Vector3(0, along.z, -along.y)
	var long := _rng.randf_range(0.40, 0.52) - 0.07 * absf(i)
	var middle := []
	for k in STEPS:
		var f := float(k) / (STEPS - 1)
		var o := _at("Head") + along * lerpf(-0.10, long, f) + Vector3(0.05 * i * (1.0 + 0.2 * f), 0, 0)
		middle.append([o + d * (_skin_at(o, d) + 0.025 + 0.03 * sin(PI * f)), d])
	_strip(middle, Vector3.RIGHT, 0.075, ["Head"])


## A long lock on the outside of the tail, reaching a little below it.
func _tail_lock(around: float) -> void:
	var path := []
	for b in TAIL_BONES.slice(1):
		path.append(_at(b))
	path.append(_at("Tail7") + Vector3(0, -0.45 - _rng.randf_range(0.0, 0.28), -0.10))
	var middle := []
	var steps := 9
	for k in steps:
		var f := float(k) / (steps - 1)
		var g := f * (path.size() - 1)
		var i := mini(int(g), path.size() - 2)
		var p: Vector3 = path[i].lerp(path[i + 1], g - i)
		var d := Vector3(cos(around), 0, sin(around))
		var r := 0.10 + 0.10 * sin(PI * minf(f * 1.25, 1.0))
		middle.append([p + d * r * (1.0 - 0.75 * maxf(0.0, f - 0.75) * 4.0), d])
	_strip(middle, Vector3(-sin(around), 0, cos(around)), 0.10, TAIL_BONES)


## A flat strip along the middle points, narrowing to a tip. Each entry is [point, outward direction].
func _strip(middle: Array, across: Vector3, half: float, bones: Array) -> void:
	var first := _pts.size()
	var u := _rng.randf()
	for k in middle.size():
		var f := float(k) / (middle.size() - 1)
		var w := half * (1.0 - 0.92 * pow(f, 1.6)) * (0.75 + 0.25 * minf(f * 5.0, 1.0))
		for s in [-1.0, 1.0]:
			var p: Vector3 = middle[k][0] + across * w * s
			_pts.append(p)
			_normals.append((middle[k][1] as Vector3 + across * 0.35 * s).normalized())
			_uvs.append(Vector2(u + 0.25 * s, f))
			_weigh(p, bones)
		if k > 0:
			var i := first + k * 2
			var quad := [i - 2, i - 1, i, i - 1, i + 1, i]
			if (_pts[i - 1] - _pts[i - 2]).cross(_pts[i] - _pts[i - 2]).dot(middle[k][1]) > 0.0:
				quad.reverse()      # the outer side is the front, so it gets the light
			_index.append_array(quad)


## Two nearest bones of the chain carry the point.
func _weigh(p: Vector3, chain: Array) -> void:
	var near := []
	for b in chain:
		near.append([_at(b).distance_to(p), b])
	near.sort_custom(func(x, y): return x[0] < y[0])
	var a: Array = near[0]
	var b: Array = near[1] if near.size() > 1 else near[0]
	var w: float = b[0] / maxf(a[0] + b[0], 0.0001) if near.size() > 1 else 1.0
	_bones.append_array([_s.find_bone(a[1]), _s.find_bone(b[1]), 0, 0])
	_weights.append_array([w, 1.0 - w, 0.0, 0.0])
