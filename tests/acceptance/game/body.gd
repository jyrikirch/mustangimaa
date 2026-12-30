extends RefCounted
## Measures what a model really looks like now: skins the vertices on the CPU with the current bone poses, so the
## 3D tests see real meshes and real movement, not what the game says about itself. Works without a display.

const PLAIN_POINTS := 8          # an untextured mesh with this few different points is a box, whatever its class
const TEXTURE_PARAMS := ["albedo_texture", "normal_texture", "roughness_texture"]

var node: Node3D                 # the model's root
var skeleton: Skeleton3D
var surfaces: Array = []         # {mi, surface, verts: Array of vertex refs, tris: PackedInt32Array}
var _by_bone := {}               # bone name -> Array of vertex refs
## A vertex ref is [mi, [bone, weight, point, bone, weight, point, ...], surface index in `surfaces`, its number].
var _count := 0


func _init(root: Node3D) -> void:
	node = root
	if root == null:
		return
	for s in root.find_children("*", "Skeleton3D", true, false):
		if s.is_visible_in_tree():
			skeleton = s
			break
	if skeleton == null:
		return
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh != null and mi.skin != null and mi.get_node_or_null(mi.skeleton) == skeleton and mi.is_visible_in_tree():
			_read(mi)


func _read(mi: MeshInstance3D) -> void:
	var bones := PackedInt32Array()
	for b in mi.skin.get_bind_count():
		var n := mi.skin.get_bind_name(b)
		bones.append(skeleton.find_bone(n) if n != &"" else mi.skin.get_bind_bone(b))
	for s in mi.mesh.get_surface_count():
		var a: Array = mi.mesh.surface_get_arrays(s)
		var pts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		if pts.is_empty() or a[Mesh.ARRAY_BONES] == null:
			continue
		var per: int = a[Mesh.ARRAY_BONES].size() / pts.size()
		var refs := []
		for i in pts.size():
			var parts := []
			var best := -1
			var best_w := 0.0
			for k in per:
				var w: float = a[Mesh.ARRAY_WEIGHTS][i * per + k]
				if w <= 0.001:
					continue
				var bind: int = a[Mesh.ARRAY_BONES][i * per + k]
				parts.append_array([bones[bind], w, mi.skin.get_bind_pose(bind) * pts[i]])
				if w > best_w:
					best_w = w
					best = bones[bind]
			var ref := [mi, parts, surfaces.size(), _count]
			_count += 1
			refs.append(ref)
			if best >= 0:
				var bn := skeleton.get_bone_name(best)
				if not _by_bone.has(bn):
					_by_bone[bn] = []
				_by_bone[bn].append(ref)
		var idx = a[Mesh.ARRAY_INDEX]
		if idx == null or idx.is_empty():
			idx = PackedInt32Array(range(pts.size()))
		surfaces.append({"mi": mi, "surface": s, "verts": refs, "tris": idx})


func ok() -> bool:
	return skeleton != null and not surfaces.is_empty()


func vertex_count() -> int:
	var n := 0
	for s in surfaces:
		n += s["verts"].size()
	return n


func has_bone(bone: String) -> bool:
	return skeleton != null and skeleton.find_bone(bone) >= 0


## World position of a bone.
func bone(name: String) -> Vector3:
	return (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(name))).origin


func bone_transform(name: String) -> Transform3D:
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(name))


## How a bone has turned from its rest pose, in world directions: turn * Vector3.UP is "up" of that body part.
func bone_turn(name: String) -> Basis:
	var b := skeleton.find_bone(name)
	return skeleton.global_basis.orthonormalized() * skeleton.get_bone_global_pose(b).basis.orthonormalized() \
		* skeleton.get_bone_global_rest(b).basis.orthonormalized().inverse()


## The models look along +z of their skeleton and have their left side on +x.
func forward() -> Vector3:
	var f := skeleton.global_basis.z
	f.y = 0.0
	return f.normalized()


func left() -> Vector3:
	var l := skeleton.global_basis.x
	l.y = 0.0
	return l.normalized()


## Vertices that follow one of these bones more than any other bone.
func group(bone_names: Array) -> Array:
	var out := []
	for b in bone_names:
		out.append_array(_by_bone.get(b, []))
	return out


func point(ref: Array) -> Vector3:
	var p := Vector3.ZERO
	var parts: Array = ref[1]
	for i in range(0, parts.size(), 3):
		p += parts[i + 1] * (skeleton.get_bone_global_pose(parts[i]) * (parts[i + 2] as Vector3))
	return ref[0].global_transform * p


func lowest(refs: Array) -> float:
	var y := INF
	for r in refs:
		y = minf(y, point(r).y)
	return y


func highest(refs: Array) -> float:
	var y := -INF
	for r in refs:
		y = maxf(y, point(r).y)
	return y


func all_vertices() -> Array:
	var out := []
	for s in surfaces:
		out.append_array(s["verts"])
	return out


## The surface that most of these vertices belong to; skip: surface numbers not to count.
func main_surface(refs: Array, skip := []) -> int:
	var count := {}
	for r in refs:
		if not skip.has(r[2]):
			count[r[2]] = count.get(r[2], 0) + 1
	var best := -1
	for s in count:
		if best < 0 or count[s] > count[best]:
			best = s
	return best


## The visible colour of a surface before light: albedo colour times the mean of the albedo texture. null when the
## material is not a BaseMaterial3D (StandardMaterial3D or ORMMaterial3D).
func colour(surface: int):
	if surface < 0:
		return null
	return material_colour(surfaces[surface]["mi"].get_active_material(surfaces[surface]["surface"]))


static func material_colour(m):
	if not (m is BaseMaterial3D):
		return null
	var c: Color = m.albedo_color
	if m.albedo_texture != null:
		var img: Image = m.albedo_texture.get_image()
		if img != null and not img.is_empty():
			img = img.duplicate()
			if img.is_compressed():
				img.decompress()
			img.resize(1, 1, Image.INTERPOLATE_LANCZOS)
			c *= img.get_pixel(0, 0)
	return c


static func lab(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	var x := (0.4124564 * l.r + 0.3575761 * l.g + 0.1804375 * l.b) / 0.95047
	var y := 0.2126729 * l.r + 0.7151522 * l.g + 0.0721750 * l.b
	var z := (0.0193339 * l.r + 0.1191920 * l.g + 0.9503041 * l.b) / 1.08883
	var f := func(t: float) -> float: return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0
	return Vector3(116.0 * f.call(y) - 16.0, 500.0 * (f.call(x) - f.call(y)), 200.0 * (f.call(y) - f.call(z)))


## Colour difference, CIE76.
static func delta_e(a: Color, b: Color) -> float:
	return lab(a).distance_to(lab(b))


## WCAG contrast ratio.
static func contrast(a: Color, b: Color) -> float:
	var la := a.srgb_to_linear().get_luminance()
	var lb := b.srgb_to_linear().get_luminance()
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


# ---------------------------------------------------------------- plain meshes (scenery, saddle, rails)

static func textured(m) -> bool:
	if m is BaseMaterial3D:
		return TEXTURE_PARAMS.any(func(p): return m.get(p) != null)
	if m is ShaderMaterial and m.shader != null:
		for u in m.shader.get_shader_uniform_list():
			if u["type"] == TYPE_OBJECT and m.get_shader_parameter(u["name"]) != null:
				return true
	return false


static func mesh_of(gi: GeometryInstance3D) -> Mesh:
	if gi is MeshInstance3D:
		return gi.mesh
	if gi is MultiMeshInstance3D and gi.multimesh != null:
		return gi.multimesh.mesh
	return null


static func materials_of(gi: GeometryInstance3D) -> Array:
	if gi.material_override != null:
		return [gi.material_override]
	var mesh := mesh_of(gi)
	var out := []
	if mesh == null:
		return out
	for s in mesh.get_surface_count():
		out.append(gi.get_active_material(s) if gi is MeshInstance3D else mesh.surface_get_material(s))
	return out


## A "lihtkuju": an engine primitive (box, cylinder, sphere, plane, ...) or a home-made box without any texture.
static func plain_shape(gi: GeometryInstance3D) -> bool:
	var mesh := mesh_of(gi)
	if mesh == null:
		return gi is CSGShape3D
	if materials_of(gi).any(textured):
		return false
	if mesh is PrimitiveMesh:
		return true
	return different_points(mesh, PLAIN_POINTS + 1) <= PLAIN_POINTS


static func different_points(mesh: Mesh, enough: int) -> int:
	var seen := {}
	for s in mesh.get_surface_count():
		for p in mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			seen[p.snapped(Vector3.ONE * 0.001)] = true
			if seen.size() >= enough:
				return seen.size()
	return seen.size()


## Every visible drawn node below (and including) root.
static func drawn(root: Node) -> Array:
	var out := []
	var all := root.find_children("*", "GeometryInstance3D", true, false)
	if root is GeometryInstance3D:
		all.append(root)
	for g in all:
		# Models being photographed in a side viewport (far-tree pictures) are not part of the world.
		if g.is_visible_in_tree() and g.get_viewport() == root.get_viewport() and (mesh_of(g) != null or g is CSGShape3D):
			out.append(g)
	return out


## World box around everything drawn below root.
static func world_box(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for g in drawn(root):
		if g is MeshInstance3D:
			var b: AABB = g.global_transform * g.mesh.get_aabb()
			out = b if first else out.merge(b)
			first = false
	return out


## World triangles (flat Array of Vector3) of one mesh instance, skinned when it has a skin.
static func triangles(mi: MeshInstance3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	var sk: Skeleton3D = mi.get_node_or_null(mi.skeleton) if mi.skin != null else null
	for s in mi.mesh.get_surface_count():
		var a: Array = mi.mesh.surface_get_arrays(s)
		var pts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var world := PackedVector3Array()
		if sk != null and a[Mesh.ARRAY_BONES] != null:
			var per: int = a[Mesh.ARRAY_BONES].size() / pts.size()
			for i in pts.size():
				var p := Vector3.ZERO
				for k in per:
					var w: float = a[Mesh.ARRAY_WEIGHTS][i * per + k]
					if w > 0.0:
						var bind: int = a[Mesh.ARRAY_BONES][i * per + k]
						var n := mi.skin.get_bind_name(bind)
						var b: int = sk.find_bone(n) if n != &"" else mi.skin.get_bind_bone(bind)
						p += w * (sk.get_bone_global_pose(b) * (mi.skin.get_bind_pose(bind) * pts[i]))
				world.append(mi.global_transform * p)
		else:
			world = mi.global_transform * pts
		var idx = a[Mesh.ARRAY_INDEX]
		if idx == null or idx.is_empty():
			out.append_array(world)
		else:
			for i in idx:
				out.append(world[i])
	return out
