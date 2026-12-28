extends Node3D
## Everything built by people (FR-032 AC-1): the stable with its two stalls, the barn, silo, windmill and well, the
## fences and gates, and the start and finish marks. Each thing tells `scenery` what it is and `solids` where it
## stops the walking character.

const Map = preload("res://src/game/farm_map.gd")
const Catalog = preload("res://src/core/catalog.gd")
const Materials = preload("res://src/game/materials.gd")
const MODEL := "res://assets/models/hooned/%s.fbx"
const FENCE_LENGTH := 5.7          # metres of one fence model from post to post
const FENCE_CELL := 6              # so many pieces are drawn together
const EAVES := 2.15                # metres; the roof of the stable begins above this
const LOW := 2.9                   # metres; the camera stays below this; the wheel of the windmill and the roof of the barn are above
const LENS_ROOM := 0.2             # metres between the camera and a building
const ROUND := ["Silo", "Windmill", "Well"]
const SIGN_PIXEL := 0.0040         # metres of one letter pixel on a stall's name board
const SIGN_WIDTH := 2.5            # metres of the board that a name may fill

var scenery := {}                  # kind -> [{node, transform}]
var solids: Array[Rect2] = []
var _filled := []                  # [up to EAVES, up to LOW, round] of every building, with room for the camera
var signs := {}                    # stall number -> Label3D with the horse's name
var _meshes := {}


func _init() -> void:
	name = "Buildings"
	_stable()
	for b in Map.BUILDINGS:
		var at: Array = Map.BUILDINGS[b]
		_building(b, at[0], at[1], at[2], 0.35)
	_well()
	for t in scenery["building"] + scenery["water"]:
		_note_filled(t["node"])
	_fence(Map.PADDOCK_FENCE, Map.PADDOCK_GATE, Materials.FENCE_BROWN, 2.9)
	_fence(Map.ARENA_FENCE, Map.ARENA_GATE, Materials.FENCE_WHITE, 2.9)
	_fence(Map.FARM_FENCE, Vector2.ZERO, Materials.FENCE_BROWN, FENCE_LENGTH)
	for id in Map.TRACK_START:
		_mark("start", id, 0.0)
		_mark("finish", id, float(Catalog.COURSES[id]["finish"]))


func _list(kind: String, node: Node3D, at: Transform3D) -> void:
	if not scenery.has(kind):
		scenery[kind] = []
	scenery[kind].append({"node": node, "transform": at})


func _place(node: Node3D, at: Vector3, yaw := 0.0, size := 1.0) -> Node3D:
	node.position = at
	node.rotation_degrees.y = yaw
	node.scale = Vector3.ONE * size
	add_child(node)
	return node


func _mesh(model: String) -> Mesh:
	if not _meshes.has(model):
		_meshes[model] = Materials.dressed(MODEL % model, Materials.paint)
	return _meshes[model]


func _instance(mesh: Mesh, material: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	return mi


## A building model; eaves = how far its roof hangs over the walls, which are what stops the character.
func _building(model: String, at: Vector2, yaw: float, size: float, eaves: float) -> MeshInstance3D:
	var mi := _instance(_mesh(model))
	mi.name = model
	_place(mi, Vector3(at.x, 0, at.y), yaw, size)
	_list("building", mi, mi.transform)
	var b: AABB = mi.transform * mi.mesh.get_aabb()
	if model == "BigBarn":     # hardly any eaves at the back
		eaves = 0.15
	if model == "Silo":        # round, without eaves
		eaves = 0.0
	if model == "Windmill":        # the wheel is high up; the tower on its stone foot stands in the way
		b = AABB(Vector3(at.x - 1.7, 0, at.y - 1.7), Vector3(3.4, 0.3, 3.4))
		eaves = 0.0
		_box(self, b.size, b.get_center(), Materials.surface("noise", Color(0.80, 0.78, 0.74), 0.7))
	solids.append(Rect2(b.position.x, b.position.z, b.size.x, b.size.z).grow(-eaves))
	return mi


## What a building fills on the ground: up to EAVES its walls, up to LOW its walls and the edge of a low roof.
func _note_filled(mi: MeshInstance3D) -> void:
	var at := Vector2(mi.position.x, mi.position.z)
	var walls := Rect2(at, Vector2.ZERO)
	var all := walls
	for s in mi.mesh.get_surface_count():
		for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			var p := mi.transform * v
			if p.y < EAVES:
				walls = walls.expand(Vector2(p.x, p.z))
			if p.y < LOW:
				all = all.expand(Vector2(p.x, p.z))
	_filled.append([walls.grow(LENS_ROOM), all.grow(LENS_ROOM), ROUND.has(mi.name)])


## Whether p, below LOW, is in a building or so close to it that the camera would look into it.
func in_building(p: Vector3) -> bool:
	for e in _filled:
		var r: Rect2 = e[0] if p.y < EAVES else e[1]
		var q := Vector2(p.x, p.z)
		if r.has_point(q) and (not e[2] or ((q - r.get_center()) / r.size * 2.0).length() < 1.0):
			return true
	return false


func _box(parent: Node3D, size: Vector3, at: Vector3, m: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	var mi := _instance(b, m)
	mi.position = at
	parent.add_child(mi)
	return mi


## The open barn has two bays: each is a stall with a straw bed, a partition, a hay pile and a sign with a name.
func _stable() -> void:
	var barn := _building("OpenBarn", Map.STABLE, 0.0, Map.STABLE_SIZE, 0.35)
	barn.position.y = -Map.STABLE_FLOOR
	scenery["building"][-1]["transform"] = barn.transform
	# Light thrown back from the sunny yard, so a dark horse is seen under the roof. It has no shadow and costs little.
	var glow := OmniLight3D.new()
	glow.position = Vector3(Map.STABLE.x, 1.5, Map.STABLE.y + 3.9)
	glow.light_color = Color(1.0, 0.92, 0.78)
	glow.light_energy = 1.1
	glow.light_specular = 0.1
	glow.omni_range = 6.0
	add_child(glow)
	# Room for the camera beside the walls; in front of the horses the character may stand as near as always.
	solids[-1] = solids[-1].grow_individual(0.2, 0.0, 0.2, -0.15)
	var straw := Materials.surface("straw", Color.WHITE, 0.8)
	var plank := Materials.wood(Color(0.50, 0.36, 0.23), Vector3(0.25, 2.0, 2.0))
	for i in Map.STALLS.size():
		var stall := Node3D.new()
		stall.name = "Stall%d" % (i + 1)
		_place(stall, Vector3(Map.STALLS[i].x, 0, Map.STALLS[i].y))
		_box(stall, Vector3(2.82, 0.02, 5.6), Vector3(0, 0.0, -1.35), straw)
		if i == 0:      # the partition between the two
			for y in [0.30, 0.70, 1.10]:
				_box(stall, Vector3(0.06, 0.22, 3.8), Vector3(1.41, y, -1.8), plank)
		var hay := _instance(_mound(0.50, 0.26), straw)
		hay.name = "Hay"
		hay.position = Vector3(0, 0, 1.14)
		stall.add_child(hay)
		_box(stall, Vector3(2.70, 0.34, 0.06), Vector3(0, 0.27, 1.76), plank)
		var text := Label3D.new()
		text.position = Vector3(0, 0.27, 1.796)
		text.pixel_size = SIGN_PIXEL
		text.font_size = 56
		text.outline_size = 0
		text.modulate = Color(1.0, 0.96, 0.86)
		stall.add_child(text)
		signs[i] = text
		_list("stall_box", stall, stall.transform)


## A low round heap (hay), made here.
func _mound(radius: float, height: float) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 5
	var n := 14
	for i in rings + 1:
		var f := float(i) / rings
		for k in n:
			var a := TAU * k / n
			var bump := rng.randf_range(0.88, 1.10) if i > 0 else 1.0
			st.add_vertex(Vector3(cos(a) * radius * f * bump, height * cos(f * PI / 2.0) * bump, sin(a) * radius * f * 0.8 * bump))
	for i in rings:
		for k in n:
			var a := i * n + k
			var b := i * n + (k + 1) % n
			for x in [a, a + n, b, b, a + n, b + n]:
				st.add_index(x)
	st.generate_normals()
	return st.commit()


func _well() -> void:
	var well := _instance(_mesh("Well"))
	well.name = "Well"
	_place(well, Vector3(Map.WELL.x, 0, Map.WELL.y), 30.0, 0.9)
	_list("water", well, well.transform)
	solids.append(Rect2(Map.WELL - Vector2(0.75, 0.75), Vector2(1.5, 1.5)))


# ---------------------------------------------------------------- fences

## A fence around r with a gate opening on its south side between gate.x and gate.y (none when they are equal).
func _fence(r: Rect2, gate: Vector2, color: Color, piece: float) -> void:
	var nw := r.position
	var se := r.end
	var runs := [[nw, Vector2(se.x, nw.y)], [Vector2(nw.x, nw.y), Vector2(nw.x, se.y)], [Vector2(se.x, nw.y), se]]
	if gate.x == gate.y:
		runs.append([Vector2(nw.x, se.y), se])
	else:
		runs.append([Vector2(nw.x, se.y), Vector2(gate.x, se.y)])
		runs.append([Vector2(gate.y, se.y), se])
		_gate(Vector2(gate.x, se.y), Vector2(gate.y, se.y), color)
	for run in runs:
		_fence_run(run[0], run[1], color, piece)


func _fence_run(a: Vector2, b: Vector2, color: Color, piece: float) -> void:
	var n := maxi(1, roundi(a.distance_to(b) / piece))
	var d := (b - a) / n
	var half := Vector2(0.15, 0.15)
	solids.append(Rect2(a.min(b) - half, (b - a).abs() + half * 2.0))
	var mesh := _fence_mesh(color)
	for first in range(0, n, FENCE_CELL):
		var count := mini(FENCE_CELL, n - first)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = count
		var mid := a + d * (first + count / 2.0)
		var mi := MultiMeshInstance3D.new()
		mi.name = "Fence"
		mi.position = Vector3(mid.x, 0, mid.y)
		mi.multimesh = mm
		add_child(mi)
		for k in count:
			var c := a + d * (first + k + 0.5) - mid
			var local := Transform3D(Basis(Vector3.UP, -d.angle()).scaled_local(Vector3(d.length() / FENCE_LENGTH, 1.08, 1.0)), Vector3(c.x, 0, c.y))
			mm.set_instance_transform(k, local)
			_list("fence", mi, mi.transform * local)


func _fence_mesh(color: Color) -> Mesh:
	var key := "fence" + color.to_html()
	if not _meshes.has(key):
		_meshes[key] = Materials.dressed(MODEL % "Fence", func(_n): return Materials.wood(color, Vector3(0.3, 2.5, 2.5)))
	return _meshes[key]


## Two tall capped posts on both sides of an opening.
func _gate(a: Vector2, b: Vector2, color: Color) -> void:
	var gate := Node3D.new()
	gate.name = "Gate"
	var mid := (a + b) / 2.0
	_place(gate, Vector3(mid.x, 0, mid.y))
	var m := Materials.wood(color)
	for p in [a, b]:
		_box(gate, Vector3(0.2, 1.55, 0.2), Vector3(p.x - mid.x, 0.775, 0), m)
		_box(gate, Vector3(0.28, 0.07, 0.28), Vector3(p.x - mid.x, 1.58, 0), m)
		solids.append(Rect2(p - Vector2(0.15, 0.15), Vector2(0.3, 0.3)))
	_list("gate", gate, gate.transform)


# ---------------------------------------------------------------- start and finish

## Two posts beside the track with a pennant: green at the start, a chequered board at the finish.
func _mark(kind: String, course: String, d: float) -> void:
	var at := Map.track_point(course, d)
	var mark := Node3D.new()
	mark.name = "%s_%s" % [kind.capitalize(), course]
	_place(mark, Vector3(at[0].x, 0, at[0].y), at[1])
	var post := Materials.wood(Materials.FENCE_WHITE)
	var board := Materials.wood(Color(0.16, 0.45, 0.22)) if kind == "start" else Materials.surface("checker", Color.WHITE, 1.25)
	for side in [-1.0, 1.0]:
		_box(mark, Vector3(0.11, 1.9, 0.11), Vector3(0, 0.95, 2.4 * side), post)
		_box(mark, Vector3(0.05, 0.42, 0.72), Vector3(0, 1.62, 2.82 * side), board)
		var p: Vector3 = mark.transform * Vector3(0, 0, 2.4 * side)
		solids.append(Rect2(Vector2(p.x, p.z) - Vector2(0.15, 0.15), Vector2(0.3, 0.3)))
	_list(kind, mark, mark.transform)
