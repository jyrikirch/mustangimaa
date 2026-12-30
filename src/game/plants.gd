extends Node3D
## Trees, bushes, rocks, flowers and grass (FR-032). Everything is placed once with a fixed seed and drawn in groups.
## A tree near the camera is the real model; farther away it is a picture of the same model from the same side
## (shaders/far_tree.gdshader). `scenery` lists every drawn copy, `solids` what stops the walking character.

const Map = preload("res://src/game/farm_map.gd")
const Materials = preload("res://src/game/materials.gd")
const FAR := preload("res://src/game/shaders/far_tree.gdshader")
const NATURE := "res://assets/models/loodus/"
const FAR_PICTURE := "res://assets/models/far/%s.webp"

const TREES := {
	"tree_birch": ["BirchTree_1.gltf", "BirchTree_2.gltf", "BirchTree_5.gltf"],
	"tree_broadleaf": ["NormalTree_1.fbx", "NormalTree_2.fbx", "NormalTree_4.fbx"],
	"tree_conifer": ["PineTree_1.fbx", "PineTree_2.fbx", "PineTree_5.fbx"]}
const STOPS := {"PineTree_5.fbx": 0.95}    # model units: its branches hang so low that nobody walks in under them; else the trunk stops
const BUSHES := ["Bush.gltf", "Bush_Large.gltf", "Bush_Flowers.gltf"]
const FLOWERS := ["Flower_1_Clump.gltf", "Flower_2_Clump.gltf", "Flower_3_Clump.gltf", "Flower_4_Clump.gltf"]
const BLUE := ["Flower_1_Clump.gltf", "Flower_3_Clump.gltf"]
const ROCKS := ["Rock_1.fbx", "Rock_2.fbx", "Rock_3.fbx", "Rock_5.fbx"]
const GRASS := ["Grass_Small.gltf", "Grass_Large.gltf"]

const NEAR := 36.0               # up to here a tree is the real model
const REACH := 40.0               # trees farther than this outside the fence are never near the camera
const TREE_CELL := 10.0
const GRASS_CELL := 14.0
const GRASS_RANGE := 34.0
const FLOWER_CELL := 26.0
const FLOWER_RANGE := 46.0
const GRASS_COUNT := 92000
const LEAF_CELL := 0.4            # model units; how finely the camera is kept out of the leaves

var scenery := {}
var solids: Array[Rect2] = []
var _rng := RandomNumberGenerator.new()
var _grass: Array[MultiMeshInstance3D] = []
var _grass_entries := {}          # MultiMeshInstance3D -> its transforms
var _clear := Map.clear_lines()
var _leaves := {}                 # model -> cells near its wood and leaves
var _thick := {}                  # ground cell -> [[model, inverse transform]] for the camera
var _height: Callable


func setup(height: Callable) -> void:
	name = "Plants"
	_height = height
	_rng.seed = 7
	_trees()
	_low_plants()
	_grow_grass()


func _spot(p: Vector2, small: float, large: float, sink := 0.03) -> Transform3D:
	var k := _rng.randf_range(small, large)
	var b := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(k, k * _rng.randf_range(0.92, 1.12), k))
	return Transform3D(b, Vector3(p.x, float(_height.call(p)) - sink, p.y))


## Whether nothing built, no path and no ride line is within margin of p.
func _free(p: Vector2, margin: float) -> bool:
	if Map.ARENA_FENCE.grow(margin).has_point(p):
		return false
	for r in [Rect2(-22.5, -6.5, 12, 14), Rect2(-9, -28.5, 26, 16)]:
		if r.grow(margin).has_point(p):
			return false
	for l in _clear:
		var q := Geometry2D.get_closest_point_to_segment(p, l[0], l[1])
		if p.distance_to(q) < float(l[2]) * 0.5 + margin:
			return false
	return absf(p.x - Map.FARM_FENCE.position.x) > 0.8 and absf(p.x - Map.FARM_FENCE.end.x) > 0.8 \
		and absf(p.y - Map.FARM_FENCE.position.y) > 0.8 and absf(p.y - Map.FARM_FENCE.end.y) > 0.8


func _list(kind: String, node: Node3D, at: Transform3D) -> void:
	if not scenery.has(kind):
		scenery[kind] = []
	scenery[kind].append({"node": node, "transform": at})


# ---------------------------------------------------------------- trees

func _trees() -> void:
	var spots := []            # points, so trees keep their distance
	var by_model := {}
	var kinds := TREES.keys()
	var add := func(p: Vector2, gap: float) -> void:
		for q in spots:
			if q.distance_squared_to(p) < gap * gap:
				return
		spots.append(p)
		var kind: String = kinds[spots.size() % kinds.size()]
		var model: String = TREES[kind][_rng.randi() % TREES[kind].size()]
		var key := [kind, model]
		if not by_model.has(key):
			by_model[key] = []
		# Trees stand almost the same way round, so the model and its picture show the same side in the same light.
		var t := _spot(p, 1.25, 1.95) if kind != "tree_conifer" else _spot(p, 1.5, 2.3)
		t.basis = Basis(Vector3.UP, _rng.randf_range(-0.2, 0.2)).scaled(t.basis.get_scale())
		by_model[key].append(t)
	var farm := Map.FARM_FENCE
	for i in 260:              # single trees and small groups on the farm
		var p := Vector2(_rng.randf_range(farm.position.x + 4, farm.end.x - 4), _rng.randf_range(farm.position.y + 4, farm.end.y - 4))
		if spots.size() < 40 and _free(p, 5.5) and not Map.PADDOCK_FENCE.grow(5.0).has_point(p):
			add.call(p, 11.0)
	for i in 420:              # the wood around it
		var p := _around(farm, 5.0 + 95.0 * pow(_rng.randf(), 1.5))
		add.call(p, 4.6)
	for key in by_model:
		_plant_trees(key[0], key[1], by_model[key])


## A random point at distance d outside r.
func _around(r: Rect2, d: float) -> Vector2:
	var g := r.grow(d)
	var at := _rng.randf() * 2.0 * (g.size.x + g.size.y)
	if at < g.size.x:
		return g.position + Vector2(at, 0)
	at -= g.size.x
	if at < g.size.y:
		return Vector2(g.end.x, g.position.y + at)
	at -= g.size.y
	if at < g.size.x:
		return Vector2(g.position.x + at, g.end.y)
	return Vector2(g.position.x, g.position.y + at - g.size.x)


func _plant_trees(kind: String, model: String, all: Array) -> void:
	var stem := model.get_basename()
	var mesh := Materials.dressed(NATURE + model, Materials.plant)
	var quad := _far_quad(stem, mesh)
	var near := []
	var far := []
	for t: Transform3D in all:
		(near if Map.FARM_FENCE.grow(REACH).has_point(Vector2(t.origin.x, t.origin.z)) else far).append(t)
	if not far.is_empty():
		_group(kind, quad, far, Vector3.ZERO, false)
	var box := AABB(Vector3(-TREE_CELL, -20, -TREE_CELL), Vector3(TREE_CELL * 2.0, 44, TREE_CELL * 2.0))
	var cells := _cells(near, TREE_CELL)
	for c in cells:
		var mid := Vector3((c.x + 0.5) * TREE_CELL, 0, (c.y + 0.5) * TREE_CELL)
		var real := _group(kind, mesh, cells[c], mid, true)
		real.visibility_range_end = NEAR
		real.custom_aabb = box
		var picture := _group(kind, quad, cells[c], mid, false)
		picture.visibility_range_begin = NEAR
		picture.custom_aabb = box
	_leaves[model] = _filled(mesh)
	for t: Transform3D in near:
		_note_thick(model, t)
		var p := Vector2(t.origin.x, t.origin.z)
		if Map.FARM_FENCE.has_point(p):      # nobody walks outside the farm fence
			var trunk := Vector2.ONE * float(STOPS.get(model, 0.17)) * t.basis.get_scale().x
			solids.append(Rect2(p - trunk, trunk * 2.0))


func _far_quad(stem: String, mesh: Mesh) -> QuadMesh:
	var m := ShaderMaterial.new()
	m.shader = FAR
	m.set_shader_parameter("tex", load(FAR_PICTURE % stem))
	var q := QuadMesh.new()
	var side := picture_size(mesh)
	q.size = Vector2(side, side)
	q.center_offset = Vector3(0, side / 2.0, 0)
	q.material = m
	return q


## Side of the square that shows the whole tree from every side (also used when the pictures are taken).
static func picture_size(mesh: Mesh) -> float:
	var b := mesh.get_aabb()
	var out := maxf(Vector2(b.position.x, b.position.z).length(), Vector2(b.end.x, b.end.z).length())
	return maxf(b.end.y * 1.06, out * 1.9)


func _cells(all: Array, size: float) -> Dictionary:
	var out := {}
	for t: Transform3D in all:
		var c := Vector2i(floori(t.origin.x / size), floori(t.origin.z / size))
		if not out.has(c):
			out[c] = []
		out[c].append(t)
	return out


## One drawn group of copies of a mesh around mid.
func _group(kind: String, mesh: Mesh, all: Array, mid: Vector3, shadow: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = all.size()
	var mi := MultiMeshInstance3D.new()
	mi.name = kind
	mi.position = mid
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in all.size():
		var t: Transform3D = all[i]
		mm.set_instance_transform(i, Transform3D(t.basis, t.origin - mid))
		if kind != "grass":      # see grass()
			_list(kind, mi, t)
	add_child(mi)
	return mi


# ---------------------------------------------------------------- bushes, rocks, flowers, grass

func _low_plants() -> void:
	var farm := Map.FARM_FENCE.grow(-1.5)
	for list in [["bush", BUSHES, 22, 0.85, 1.35, 2.2], ["rock", ROCKS, 9, 0.45, 0.95, 1.8]]:
		for model in list[1]:
			var all := []
			for i in 60:
				var p := Vector2(_rng.randf_range(farm.position.x, farm.end.x), _rng.randf_range(farm.position.y, farm.end.y))
				if all.size() < int(list[2]) and _free(p, list[5]) and not Map.PADDOCK_FENCE.grow(2.0).has_point(p):
					all.append(_spot(p, list[3], list[4]))
			var mesh := Materials.dressed(NATURE + model, Materials.plant)
			_leaves[model] = _filled(mesh)
			var cells := _cells(all, FLOWER_CELL * 2.0)
			for c in cells:
				_group(list[0], mesh, cells[c], _mid(c, FLOWER_CELL * 2.0), true)
			var b := mesh.get_aabb()
			for t: Transform3D in all:
				var half := minf(b.size.x, b.size.z) * 0.36 * t.basis.get_scale().x
				solids.append(Rect2(Vector2(t.origin.x - half, t.origin.z - half), Vector2.ONE * half * 2.0))
				_note_thick(model, t)
	for model in FLOWERS:
		var all := []
		for i in 62:
			var c := Vector2(_rng.randf_range(farm.position.x, farm.end.x), _rng.randf_range(farm.position.y, farm.end.y))
			for k in 3:
				var p := c + Vector2(_rng.randfn(), _rng.randfn()) * 0.9
				if _free(p, 0.7) and farm.has_point(p):
					all.append(_spot(p, 0.65, 1.0))
		var mesh := Materials.dressed(NATURE + model, func(part): return Materials.plant("Blue" + part if BLUE.has(model) else part))
		var cells := _cells(all, FLOWER_CELL)
		for c in cells:
			_group("flower", mesh, cells[c], _mid(c, FLOWER_CELL), false).visibility_range_end = FLOWER_RANGE


func _mid(c: Vector2i, size: float) -> Vector3:
	return Vector3((c.x + 0.5) * size, 0, (c.y + 0.5) * size)


func _grow_grass() -> void:
	var area := Map.FARM_FENCE.grow(9.0)
	var yard := Rect2(-23, 0.4, 12.5, 7.0)
	var bare := [Map.ARENA_FENCE.grow(-0.15), yard, Rect2(-21.6, -5.6, 7.2, 7.6), Rect2(-4.1, -23.4, 10.2, 10.8)]
	for g in GRASS.size():
		var mesh := Materials.dressed(NATURE + GRASS[g], Materials.plant)
		var all := []
		for i in GRASS_COUNT / GRASS.size():
			var p := Vector2(_rng.randf_range(area.position.x, area.end.x), _rng.randf_range(area.position.y, area.end.y))
			if not bare.any(func(r): return r.has_point(p)):
				all.append(_spot(p, 0.45, 0.95, 0.02))
		var cells := _cells(all, GRASS_CELL)
		for c in cells:
			var mi := _group("grass", mesh, cells[c], _mid(c, GRASS_CELL), false)
			mi.visibility_range_end = GRASS_RANGE
			_grass.append(mi)
			_grass_entries[mi] = cells[c]
	show_grass(1.0)


## Draws this part of all grass tufts (FR-034): the copies are in random order, so every part is spread evenly.
func show_grass(part: float) -> void:
	for mi in _grass:
		mi.multimesh.visible_instance_count = ceili(mi.multimesh.instance_count * part)


## Every drawn tuft, like `scenery`. There are tens of thousands, so the list is made only when a test asks for it.
func grass() -> Array:
	var out := []
	for mi in _grass:
		for i in mi.multimesh.visible_instance_count:
			out.append({"node": mi, "transform": _grass_entries[mi][i]})
	return out


# ---------------------------------------------------------------- keeping the camera out of the leaves

## The cells of a model that are within one cell of its wood or leaves.
func _filled(mesh: Mesh) -> Dictionary:
	var own := {}
	for s in mesh.get_surface_count():
		for p: Vector3 in mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			own[Vector3i((p / LEAF_CELL).floor())] = true
	var out := {}
	for c: Vector3i in own:
		for x in range(-1, 2):
			for y in range(-1, 2):
				for z in range(-1, 2):
					out[c + Vector3i(x, y, z)] = true
	return out


func _note_thick(model: String, t: Transform3D) -> void:
	var b := 7.5 * t.basis.get_scale().x / 1.95
	var inv := t.affine_inverse()
	for x in range(floori((t.origin.x - b) / TREE_CELL), floori((t.origin.x + b) / TREE_CELL) + 1):
		for z in range(floori((t.origin.z - b) / TREE_CELL), floori((t.origin.z + b) / TREE_CELL) + 1):
			var c := Vector2i(x, z)
			if not _thick.has(c):
				_thick[c] = []
			_thick[c].append([model, inv])


## Whether a point is in or close to the wood or leaves of a tree, bush or rock.
func in_leaves(p: Vector3) -> bool:
	for e in _thick.get(Vector2i(floori(p.x / TREE_CELL), floori(p.z / TREE_CELL)), []):
		if _leaves[e[0]].has(Vector3i(((e[1] as Transform3D) * p / LEAF_CELL).floor())):
			return true
	return false
