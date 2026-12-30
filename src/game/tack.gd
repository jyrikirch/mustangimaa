extends Node3D
## Saddle, cloth, bridle and reins of one horse, and the rider's seat (FR-031 AC-2, AC-4). The shapes are laid over
## the horse's own surface in its standing pose and then carried by its back and head bones, read from the poses.

const Horse = preload("res://src/game/horse.gd")
const Materials = preload("res://src/game/materials.gd")
const Person = preload("res://src/game/person.gd")

const BACK := "Torso"
const SEAT_AT := 0.72          # the middle of the saddle, ahead of the back bone (model units)
const SEAT_UP := 0.085         # thickness of the seat over the horse's back
const LEAN := 0.55             # how much of the horse's lean the rider evens out
const LEAN_MAX := 13.0
const HANDS := Vector3(0.105, 0.27, 0.33)      # metres from the seat: to each side, up, forward
const STEER := 0.075           # how far the hands move apart to steer
const GIVE := 0.12
const REIN := 0.0075
const REIN_PARTS := 4          # pieces of each rein, bit to hand
const BIT := 0.93              # the bit's place along the head bone
const IRON := Vector2(0.058, 0.085)      # half width and half height of a stirrup iron (metres)

static var _meshes := {}       # the same for every horse: name -> [mesh, bone]

var saddle: MeshInstance3D
var cloth: MeshInstance3D
var reins: Array[MeshInstance3D] = []
var _bridle: MeshInstance3D
var _straps: Array[MeshInstance3D] = []
var _irons: Array[MeshInstance3D] = []
var _horse: Horse
var _steer := 0.0
var _faces: PackedVector3Array


static func clear() -> void:
	_meshes.clear()


func setup(horse: Horse) -> void:
	_horse = horse
	name = "Tack"
	horse.skeleton.add_child(self)
	if _meshes.is_empty():
		_faces = horse.mesh.mesh.get_faces()
		_make_all()
	cloth = _part("Cloth")
	saddle = _part("Saddle")
	_bridle = _part("Bridle")
	for i in 2 * REIN_PARTS:
		reins.append(_part("Rein"))
	for i in 2:
		_straps.append(_part("Rein"))
		_irons.append(_part("Iron"))
	visible = false


func _part(part: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = part
	mi.mesh = _meshes[part]
	add_child(mi)
	return mi


# ---------------------------------------------------------------- following the horse

## Puts saddle and bridle on the horse and the rider in the saddle. turning: -1 (left) .. 1 (right). fold: 0 .. 1, how
## far the rider is folded forward for a jump.
func update(rider: Person, turning: float, fold: float, delta: float) -> void:
	var s := _horse.skeleton
	var back := s.get_bone_global_pose(s.find_bone(BACK))
	saddle.transform = back
	cloth.transform = back
	_bridle.transform = s.get_bone_global_pose(s.find_bone("Head"))
	if rider == null:
		return
	_steer = move_toward(_steer, turning, 4.0 * delta)
	_seat(rider)
	rider.fold(fold, Vector3(s.global_basis.z.x, 0, s.global_basis.z.z).normalized())
	_lead_hands(rider, fold * GIVE)


## The rider sits on the middle of the saddle, turned about that point, so the seat never leaves it.
func _seat(rider: Person) -> void:
	var s := _horse.skeleton
	var rest := s.get_bone_global_rest(s.find_bone(BACK))
	var turn := (s.global_basis.orthonormalized() * s.get_bone_global_pose(s.find_bone(BACK)).basis.orthonormalized()
		* rest.basis.orthonormalized().inverse())
	var point: Vector3 = saddle.global_transform * (_meshes["Seat"] as Vector3)
	var ahead := turn * Vector3.BACK
	var lean := clampf(atan2(ahead.y, Vector2(ahead.x, ahead.z).length()) * LEAN, -deg_to_rad(LEAN_MAX), deg_to_rad(LEAN_MAX))
	var b := turn * Basis(Vector3.RIGHT, lean)
	rider.global_transform = Transform3D(b, point)
	var hips := rider.bone("Hips").origin
	rider.global_position += point + b * Vector3(0, SEAT_TO_HIPS, 0) - hips


const SEAT_TO_HIPS := 0.075     # metres from the saddle to the rider's hip bone


## give: metres the hands go forward in a jump, so the horse gets rein.
func _lead_hands(rider: Person, give: float) -> void:
	var head := _horse.skeleton.global_transform * _bridle.transform
	var unit := _horse.size
	var b := rider.global_basis.orthonormalized()
	var seat: Vector3 = saddle.global_transform * (_meshes["Seat"] as Vector3)
	for i in 2:
		var side: String = ["L", "R"][i]
		var out: float = [1.0, -1.0][i]
		var pull := _steer * STEER * out        # turning right: the right hand back and out, the left hand forward
		var at := seat + b * Vector3(HANDS.x * out + maxf(-pull, 0.0) * 0.6 * out, HANDS.y, HANDS.z + pull + give)
		rider.hold(side, at)
		var hand := rider.bone("Middle1." + side).origin + b * Vector3(0, 0, 0.03)
		var bit := head * (_meshes["Bit"][i] as Vector3)
		var last := bit
		for k in REIN_PARTS:
			var f := float(k + 1) / REIN_PARTS
			# The rein hangs a little and lies around the outside of the neck, not through it.
			var bow := sin(PI * f) * unit / 0.44
			var p := bit.lerp(hand, f) + b * Vector3(0.105 * out * bow, -0.05 * bow, 0)
			_stretch(reins[i * REIN_PARTS + k], last, p, REIN)
			last = p
		_hang_stirrup(rider, i, side, out, b)


## The stirrup hangs from the saddle to the rider's foot.
func _hang_stirrup(rider: Person, i: int, side: String, out: float, b: Basis) -> void:
	var foot := rider.bone("Foot." + side).origin + b * Vector3(0.01 * out, 0.035, 0.075)
	_irons[i].global_transform = Transform3D(b, foot)
	var top: Vector3 = saddle.global_transform * (_meshes["Strap"][i] as Vector3)
	_stretch(_straps[i], top, foot + b * Vector3(0, IRON.y, 0), REIN * 1.8)


## Lays a piece of rein or strap from a to b.
func _stretch(r: MeshInstance3D, a: Vector3, b: Vector3, thick: float) -> void:
	var y := b - a
	var x := y.cross(Vector3.UP)
	x = (Vector3.RIGHT if x.length() < 0.0001 else x).normalized() * thick
	r.global_transform = Transform3D(Basis(x, y, x.cross(y).normalized() * thick), a)


# ---------------------------------------------------------------- making the shapes

func _make_all() -> void:
	var s := _horse.skeleton
	var rest := s.get_bone_global_rest(s.find_bone(BACK))
	var inv := rest.affine_inverse()
	var z0 := rest.origin.z + SEAT_AT
	var leather := Materials.surface("leather", Color(0.27, 0.135, 0.07), 6.0)
	var dark := Materials.surface("leather", Color(0.13, 0.07, 0.045), 6.0)
	var navy := Materials.surface("leather", Color(0.065, 0.12, 0.27), 9.0)
	var white := Materials.surface("leather", Color(0.90, 0.89, 0.86), 9.0)
	var m := ArrayMesh.new()
	_sheet(m, navy, inv, z0 - 0.04, Vector2(-0.70, 0.70), Vector2(-68, 68), _even(0.035), 0.0)
	for side in [-1.0, 1.0]:      # the light trim along the lower edge of the cloth
		_sheet(m, white, inv, z0 - 0.04, Vector2(-0.70, 0.70), Vector2(64, 69) * side, _even(0.045), 0.0)
	_meshes["Cloth"] = m
	m = ArrayMesh.new()
	# The seat: deep in the middle, with a rounded lip in front (pommel) and a higher one behind (cantle); it comes
	# down to the cloth on all sides, so nothing is hollow.
	_sheet(m, leather, inv, z0, Vector2(-0.54, 0.50), Vector2(-38, 38), func(u: float, t: float) -> float:
		var rise := 0.15 * exp(-pow((t + 0.80) / 0.22, 2.0)) + 0.10 * exp(-pow((t - 0.80) / 0.20, 2.0))
		var end := 1.0 - smoothstep(0.86, 1.0, absf(t))
		return 0.05 + (SEAT_UP / 0.44 - 0.05 + rise) * (1.0 - pow(absf(u), 3.0)) * end, 0.22, 0.045)
	var straps := []
	for side in [1.0, -1.0]:
		_sheet(m, dark, inv, z0 + 0.10, Vector2(-0.28, 0.38), Vector2(26, 76) * side, _even(0.07), 0.16)
		_sheet(m, leather, inv, z0 + 0.12, Vector2(-0.05, 0.05), Vector2(68, 180) * side, _even(0.045), 0.0)
		var z := z0 + 0.10
		straps.append(inv * (_heart(z) + Vector3(side * sin(deg_to_rad(48.0)), cos(deg_to_rad(48.0)), 0) * (_radius(48.0 * side, z) + 0.085)))
	_meshes["Strap"] = straps
	_meshes["Saddle"] = m
	_meshes["Seat"] = inv * Vector3(0, _radius(0.0, z0) + _heart(z0).y + SEAT_UP / 0.44, z0)
	_make_bridle(dark)
	_make_rein(dark)
	_make_iron()


func _even(off: float) -> Callable:
	return func(_u: float, _t: float) -> float: return off


## The point inside the trunk from which the shapes are laid on.
func _heart(z: float) -> Vector3:
	return Vector3(0, 2.62, z)


## Distance from the heart of the trunk to the horse's skin, deg from straight up.
func _radius(deg: float, z: float) -> float:
	return _ray(_heart(z), Vector3(sin(deg_to_rad(deg)), cos(deg_to_rad(deg)), 0))


## Distance from o in direction d to the last surface of the horse, or to the first one (from inside the head, where the ray
## may go on into the neck).
func _ray(o: Vector3, d: Vector3, first := false) -> float:
	var best := INF if first else 0.0
	for i in range(0, _faces.size(), 3):
		if absf(_faces[i].z - o.z) > 0.8 and absf(_faces[i + 1].z - o.z) > 0.8:
			continue
		var hit = Geometry3D.ray_intersects_triangle(o, d, _faces[i], _faces[i + 1], _faces[i + 2])
		if hit != null:
			best = minf(best, o.distance_to(hit)) if first else maxf(best, o.distance_to(hit))
	return 0.0 if is_inf(best) else best      # no surface there: a strap lies at its middle, never endlessly far away (CODE-34)


## A piece laid over the trunk: along = from z to z around z0, around = from angle to angle, off(u, t) = how far it
## stands off the skin (u, t: -1..1 across and along), round = how much its corners are cut.
func _sheet(m: ArrayMesh, mat: Material, inv: Transform3D, z0: float, along: Vector2, around: Vector2, off: Callable,
		round_: float, step := 0.09) -> void:
	var nz := maxi(2, roundi((along.y - along.x) / step))
	var na := maxi(2, roundi(absf(around.y - around.x) / 7.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in nz + 1:
		var t := float(i) / nz * 2.0 - 1.0
		for j in na + 1:
			var u := float(j) / na * 2.0 - 1.0
			var a := lerpf(around.x, around.y, (u + 1.0) / 2.0)
			var z := z0 + lerpf(along.x, along.y, (t + 1.0) / 2.0) * (1.0 - round_ * u * u)
			var d := Vector3(sin(deg_to_rad(a)), cos(deg_to_rad(a)), 0)
			st.add_vertex(inv * (_heart(z) + d * (_radius(a, z) + float(off.call(u, t)))))
	_grid(st, nz, na, around.y > around.x)
	st.generate_normals()
	st.set_material(mat)
	st.commit(m)
	var made := m.surface_get_material(m.get_surface_count() - 1) as StandardMaterial3D
	made.cull_mode = BaseMaterial3D.CULL_DISABLED


func _grid(st: SurfaceTool, rows: int, columns: int, turned: bool) -> void:
	for i in rows:
		for j in columns:
			var k := i * (columns + 1) + j
			var quad := [k, k + 1, k + columns + 1, k + 1, k + columns + 2, k + columns + 1]
			if not turned:
				quad.reverse()
			for x in quad:
				st.add_index(x)


## A stirrup iron around the front of a foot: a bow over it and a flat tread under it (metres, middle at the origin).
func _make_iron() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := []
	for i in 13:
		var a := PI * 0.5 + TAU * i / 12.0
		ring.append(Vector3(cos(a) * IRON.x, maxf(sin(a), -0.55) * IRON.y, 0))
	_tube(st, Transform3D(), ring, 0.0065, 5)
	st.generate_normals()
	st.set_material(Materials.surface("leather", Color(0.62, 0.63, 0.65), 6.0))
	_meshes["Iron"] = st.commit()


## A thin tube through the points.
func _tube(st: SurfaceTool, inv: Transform3D, pts: Array, r: float, n: int) -> void:
	for i in pts.size() - 1:
		var d: Vector3 = (pts[i + 1] - pts[i]).normalized()
		var x := d.cross(Vector3.BACK if absf(d.z) < 0.9 else Vector3.UP).normalized() * r
		var y := d.cross(x).normalized() * r
		for k in n:
			var p := x * cos(TAU * k / n) + y * sin(TAU * k / n)
			var q := x * cos(TAU * (k + 1) / n) + y * sin(TAU * (k + 1) / n)
			for v in [pts[i] + p, pts[i + 1] + p, pts[i] + q, pts[i] + q, pts[i + 1] + p, pts[i + 1] + q]:
				st.add_vertex(inv * v)


## Noseband, browband and cheek straps around the head, in the head bone's own space.
func _make_bridle(leather: Material) -> void:
	var s := _horse.skeleton
	var head := s.get_bone_global_rest(s.find_bone("Head"))
	var inv := head.affine_inverse()
	var m := ArrayMesh.new()
	var side := {}
	for y in [0.30, 0.80]:
		var ring := []
		for i in 21:
			var a := TAU * i / 20.0
			var d := head.basis * Vector3(sin(a), 0, cos(a))
			var o := head * Vector3(0, y, 0.0)
			var r := _ray(o, d.normalized(), true)
			ring.append(o + d.normalized() * (r + 0.018))
			if i in [5, 15]:
				side[[y, i]] = ring[-1]
		_band(m, inv, ring, head.basis.y.normalized(), 0.028, leather)
	var bits := []
	for i in [5, 15]:
		var bit: Vector3 = side[[0.80, i]] + head.basis.y.normalized() * (BIT - 0.80)
		_band(m, inv, [side[[0.30, i]], side[[0.80, i]], bit], head.basis.z.normalized(), 0.022, leather)
		bits.append(bit)
	_meshes["Bridle"] = m
	bits.sort_custom(func(a, b): return a.x > b.x)      # the left side is on +x of the skeleton, whichever way the head bone is turned
	_meshes["Bit"] = bits.map(func(p): return inv * p)


## A flat strap along the points; across = its width direction.
func _band(m: ArrayMesh, inv: Transform3D, pts: Array, across: Vector3, half: float, leather: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in pts:
		st.add_vertex(inv * (p - across * half))
		st.add_vertex(inv * (p + across * half))
	_grid(st, pts.size() - 1, 1, true)
	st.generate_normals()
	st.set_material(leather)
	st.commit(m)


func _make_rein(leather: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tube(st, Transform3D(), [Vector3.ZERO, Vector3.UP * 0.5, Vector3.UP], 1.0, 6)
	st.generate_normals()
	st.set_material(leather)
	_meshes["Rein"] = st.commit()
