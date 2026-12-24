extends RefCounted
## The materials of the 3D world. Every material is made once and shared, so equal things are drawn together.
## Models come without materials of their own: only the names from the model files are used (tools/import/).

const MADE := "res://assets/textures/made/%s.webp"
const NATURE := "res://assets/models/loodus/"
const LEAF := preload("res://src/game/shaders/leaf.gdshader")

const PAINT := {"DarkRed": Color(0.42, 0.10, 0.07), "LightRed": Color(0.54, 0.14, 0.09),
	"White": Color(0.88, 0.85, 0.78), "RoofBlack": Color(0.22, 0.21, 0.21), "Brown": Color(0.38, 0.26, 0.17),
	"LightBrown": Color(0.52, 0.38, 0.24), "DarkBrown": Color(0.26, 0.18, 0.12), "Grey": Color(0.55, 0.55, 0.54),
	"DarkGrey": Color(0.33, 0.33, 0.33), "Black": Color(0.07, 0.07, 0.07)}
const FENCE_BROWN := Color(0.46, 0.34, 0.23)
const FENCE_WHITE := Color(0.92, 0.90, 0.84)

## Leaves and flowers: [picture, tint, how much the wind moves them, how much the light comes from above].
const LEAVES := {
	"BirchTree_Leaves": ["BirchTree_Leaves.png", Color(0.50, 0.68, 0.40), 0.03, 0.35],
	"NormalTree_Leaves": ["NormalTree_Leaves.png", Color(0.50, 0.55, 0.42), 0.03, 0.35],
	"PineTree_Leaves": ["PineTree_Leaves.png", Color(0.54, 0.62, 0.50), 0.02, 0.3],
	"Bush_Leaves": ["Bush_Leaves.png", Color(0.50, 0.54, 0.40), 0.02, 0.4],
	"Flowers": ["Flowers.png", Color(0.80, 0.76, 0.74), 0.04, 0.7],
	"BlueFlowers": ["Flowers.png", Color(0.80, 0.46, 0.66), 0.04, 0.7],      # their picture is a glaring cyan
	"Grass": ["Grass.png", Color(0.66, 0.68, 0.42), 0.10, 1.0],
}

static var _made := {}


static func _once(key: String, make: Callable) -> Material:
	if not _made.has(key):
		_made[key] = make.call()
	return _made[key]


## Frees the shared materials when the last world goes.
static func clear() -> void:
	_made.clear()


static func texture(name: String) -> Texture2D:
	return load(MADE % name)


## Painted or bare wood (also stone and metal parts): a colour with a soft grain, laid on from three sides.
static func wood(color: Color, scale := Vector3(2.0, 0.25, 2.0)) -> StandardMaterial3D:
	return _once("wood%s%s" % [color.to_html(), scale], func():
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.albedo_texture = texture("wood")
		m.uv1_triplanar = true
		m.uv1_scale = scale
		m.roughness = 0.9
		m.metallic_specular = 0.2
		return m)


static func paint(part: String) -> StandardMaterial3D:
	return wood(PAINT.get(part, Color(0.5, 0.4, 0.3)),
		Vector3(0.5, 0.5, 0.5) if part in ["RoofBlack", "Grey"] else Vector3(2.0, 0.2, 2.0))


static func surface(name: String, color := Color.WHITE, scale := 1.0) -> StandardMaterial3D:
	return _once("surface%s%s%s" % [name, color.to_html(), scale], func():
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.albedo_texture = texture(name)
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * scale
		m.roughness = 0.95
		m.metallic_specular = 0.15
		return m)


## Bark, leaves, flowers, grass and rock by the names in the nature models.
static func plant(name: String) -> Material:
	return _once("plant" + name, func():
		if LEAVES.has(name):
			var l: Array = LEAVES[name]
			var s := ShaderMaterial.new()
			s.shader = LEAF
			s.set_shader_parameter("tex", load(NATURE + l[0]))
			s.set_shader_parameter("tint", l[1])
			s.set_shader_parameter("sway", l[2])
			s.set_shader_parameter("up", l[3])
			return s
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(NATURE + ("Rocks.jpg" if name == "Rock" else name + ".jpg"))
		m.roughness = 1.0
		m.metallic_specular = 0.1
		return m)


## A mesh of a scenery model with the game's materials on it.
static func dressed(path: String, material_of: Callable) -> Mesh:
	var node: Node = load(path).instantiate()
	var mi: MeshInstance3D = node.find_children("*", "MeshInstance3D", true, false)[0]
	var mesh: Mesh = mi.mesh.duplicate()
	node.free()
	for s in mesh.get_surface_count():
		mesh.surface_set_material(s, material_of.call(mesh.surface_get_material(s).resource_name))
	return mesh
