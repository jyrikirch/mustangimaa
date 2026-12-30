extends Node3D
## One jumping obstacle (FR-033): two white wooden wings and red-and-white rails. The top rail can be knocked down
## and lies on the ground until the next ride. The obstacle stands across the node's x axis (the riding direction).

const Materials = preload("res://src/game/materials.gd")

const RAIL_LENGTH := 3.5
const RAIL_RADIUS := 0.05
const POSTS := [1.80, 2.42]        # metres from the middle, on both sides
const FALL_SECONDS := 0.55
const GLOW := Color(1.0, 0.80, 0.25)
const GLOW_ENERGY := 1.1

static var _rail_mesh: ArrayMesh
static var _boxes := {}

var posts: Array[Node3D] = []
var rails: Array[Node3D] = []      # rails[0] is the top one
var _material: StandardMaterial3D  # of this obstacle's rails, so only it can glow
var _height := 0.0
var _fall := -1.0                  # seconds since the rail was knocked, below 0 when it is up


static func clear() -> void:
	_rail_mesh = null
	_boxes.clear()


## height: metres of the upper edge of the top rail.
func setup(height: float) -> void:
	_height = height
	_material = StandardMaterial3D.new()
	_material.albedo_texture = Materials.texture("rail")
	_material.roughness = 0.7
	_material.emission = GLOW
	_material.emission_energy_multiplier = GLOW_ENERGY
	for y in ([height, height * 0.5] if height > 0.25 else [height]):
		var r := MeshInstance3D.new()
		r.name = "Rail%d" % rails.size()
		r.mesh = _rail()
		r.material_override = _material
		add_child(r)
		rails.append(r)
		r.position.y = y - RAIL_RADIUS
	var tall := maxf(height + 0.42, 0.95)
	for side in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "Wing" + ("Left" if side < 0.0 else "Right")
		add_child(wing)
		for z: float in POSTS:
			_box(wing, Vector3(0.10, tall, 0.10), Vector3(0, tall / 2.0, z * side))
			_box(wing, Vector3(0.62, 0.08, 0.12), Vector3(0, 0.04, z * side))
		for k in 3:
			_box(wing, Vector3(0.05, 0.09, POSTS[1] - POSTS[0]), Vector3(0, tall * (0.28 + 0.27 * k), (POSTS[0] + POSTS[1]) / 2.0 * side))
		posts.append(wing)


func _box(parent: Node3D, size: Vector3, at: Vector3) -> void:
	var key := str(size)
	if not _boxes.has(key):
		var b := BoxMesh.new()
		b.size = size
		_boxes[key] = b
	var mi := MeshInstance3D.new()
	mi.mesh = _boxes[key]
	mi.material_override = Materials.wood(Materials.FENCE_WHITE)
	mi.position = at
	parent.add_child(mi)


## A round pole along z; the stripes of the picture run along it.
static func _rail() -> ArrayMesh:
	if _rail_mesh != null:
		return _rail_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 10
	for i in 2:
		for k in n + 1:
			var a := TAU * k / n
			st.set_normal(Vector3(cos(a), sin(a), 0))
			st.set_uv(Vector2(i, float(k) / n))
			st.add_vertex(Vector3(cos(a) * RAIL_RADIUS, sin(a) * RAIL_RADIUS, (i - 0.5) * RAIL_LENGTH))
	for k in n:
		for x in [k, k + 1, k + n + 1, k + 1, k + n + 2, k + n + 1]:
			st.add_index(x)
	for i in 2:      # the two ends
		var first := 2 * (n + 1) + i * (n + 1)
		st.set_normal(Vector3(0, 0, i * 2 - 1))
		for k in n:
			var a := TAU * k / n
			st.set_uv(Vector2(0.02 + 0.96 * i, 0.5))
			st.add_vertex(Vector3(cos(a) * RAIL_RADIUS, sin(a) * RAIL_RADIUS, (i - 0.5) * RAIL_LENGTH))
		st.add_vertex(Vector3(0, 0, (i - 0.5) * RAIL_LENGTH))
		for k in n:
			var tri := [first + k, first + (k + 1) % n, first + n]
			if i == 0:
				tri.reverse()
			for x in tri:
				st.add_index(x)
	_rail_mesh = st.commit()
	return _rail_mesh


func glow(on: bool) -> void:
	if _material.emission_enabled != on:
		_material.emission_enabled = on


func knock() -> void:
	if _fall < 0.0:
		_fall = 0.0


func down() -> bool:
	return _fall >= 0.0


func put_up() -> void:
	_fall = -1.0
	rails[0].position = Vector3(0, _height - RAIL_RADIUS, 0)
	rails[0].rotation = Vector3.ZERO


## The knocked rail drops in a short curve, one end first, and rolls to a stop behind the obstacle.
func update(delta: float) -> void:
	if _fall < 0.0 or _fall > FALL_SECONDS + 0.6:
		return
	_fall += delta
	var f := minf(_fall / FALL_SECONDS, 1.0)
	var roll := minf(_fall / (FALL_SECONDS + 0.5), 1.0)
	var top := _height - RAIL_RADIUS
	var y := lerpf(top, RAIL_RADIUS, f * f)
	var tilt := 0.16 * sin(PI * f) * (1.0 if f < 1.0 else 0.0)
	rails[0].position = Vector3(0.75 * (1.0 - pow(1.0 - roll, 2.0)), y + tilt * RAIL_LENGTH * 0.25, 0.05 * f)
	rails[0].rotation = Vector3(tilt, 0.16 * f, -7.0 * roll)
