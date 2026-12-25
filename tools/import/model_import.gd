@tool
extends EditorScenePostImport
## Runs once when Godot imports a model under assets/models/ (set in the .import files by tools/art/prepare_models.py).
## Animated models: the hard, low-poly normals are smoothed and only the animations the game uses are kept.
## Other models: everything is joined into one mesh with one surface per material, so a tree or a barn is one node.
## Materials keep only their name; the game gives them their look (src/game/materials.gd).

const KEEP := ["Idle", "Idle_2", "Idle_Headlow", "Eating", "Walk", "Gallop", "Gallop_Jump", "Idle_Neutral", "Run",
	"Interact"]
const WELD := 0.002            # vertices closer than this are the same point
const SMOOTH_LIMIT := 0.35     # cosine of the sharpest edge that is still smoothed


func _post_import(scene: Node) -> Object:
	var skinned := not scene.find_children("*", "Skeleton3D", true, false).is_empty()
	if not skinned:
		return _joined(scene)
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		mi.mesh = _smoothed(mi.mesh)
	for ap: AnimationPlayer in scene.find_children("*", "AnimationPlayer", true, false):
		var lib := ap.get_animation_library(&"")
		for a in lib.get_animation_list():
			if not KEEP.has(String(a)):
				lib.remove_animation(a)
	return scene


func _named(m: Material) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.resource_name = m.resource_name if m != null else "-"
	return out


func _finish(im: ImporterMesh) -> ArrayMesh:
	im.generate_lods(60.0, 25.0, [])
	return im.get_mesh()


func _smoothed(src: Mesh) -> ArrayMesh:
	var normals := {}
	for s in src.get_surface_count():
		var a := src.surface_get_arrays(s)
		for i in a[Mesh.ARRAY_VERTEX].size():
			var k: Vector3 = a[Mesh.ARRAY_VERTEX][i].snapped(Vector3.ONE * WELD)
			if not normals.has(k):
				normals[k] = []
			normals[k].append(a[Mesh.ARRAY_NORMAL][i])
	var im := ImporterMesh.new()
	for s in src.get_surface_count():
		var a := src.surface_get_arrays(s)
		var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL].duplicate()
		for i in nn.size():
			var own: Vector3 = a[Mesh.ARRAY_NORMAL][i]
			var sum := Vector3.ZERO
			for o: Vector3 in normals[a[Mesh.ARRAY_VERTEX][i].snapped(Vector3.ONE * WELD)]:
				if o.dot(own) > SMOOTH_LIMIT:
					sum += o
			nn[i] = sum.normalized().snappedf(0.004)   # equal normals, so the points can be joined
		a[Mesh.ARRAY_NORMAL] = nn
		a[Mesh.ARRAY_TANGENT] = null
		var st := SurfaceTool.new()
		st.create_from_arrays(a)
		st.index()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], {}, _named(src.surface_get_material(s)))
	return _finish(im)


func _joined(scene: Node) -> Node3D:
	var tools := {}
	var names := []
	_collect(scene, Transform3D(), tools, names)
	var im := ImporterMesh.new()
	for n in names:
		var st: SurfaceTool = tools[n]
		st.index()
		var m := StandardMaterial3D.new()
		m.resource_name = n
		var a := st.commit_to_arrays()
		a[Mesh.ARRAY_TANGENT] = null
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, m)
	var root := Node3D.new()
	root.name = scene.name
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = _finish(im)
	root.add_child(mi)
	mi.owner = root
	return root


func _collect(n: Node, x: Transform3D, tools: Dictionary, names: Array) -> void:
	if n is Node3D:
		x = x * n.transform
	if n is MeshInstance3D and n.mesh != null:
		for s in n.mesh.get_surface_count():
			var key := _named(n.mesh.surface_get_material(s)).resource_name
			if not tools.has(key):
				tools[key] = SurfaceTool.new()
				names.append(key)
			tools[key].append_from(n.mesh, s, x)
	for c in n.get_children():
		_collect(c, x, tools, names)
