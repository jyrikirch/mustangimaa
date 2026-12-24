extends Node3D
## The ground, the sun and the sky (FR-032 AC-2, AC-4). The ground is one mesh: flat inside the farm fence, rolling
## hills outside it. height() is exactly the drawn surface, so feet and hooves stand on what is seen.

const Map = preload("res://src/game/farm_map.gd")
const Materials = preload("res://src/game/materials.gd")
const SKY := preload("res://src/game/shaders/sky.gdshader")
const GROUND := preload("res://src/game/shaders/ground.gdshader")

const CELL := 4.0
const SIDE := 104                     # cells along one side of the ground mesh
const CORNER := Vector2(-201, -252)   # north-west corner of the mesh
const FLAT := 4.0                     # the ground stays flat this far outside the farm fence
const HILL := 13.0
const MASK_SIZE := 512
const SUN_TURN := Vector3(-38, -52, 0)
const SUN_COLOR := Color(1.0, 0.93, 0.80)
const SUN_ENERGY := 1.35

var sun: DirectionalLight3D
var ground: MeshInstance3D
var _heights := PackedFloat32Array()


func _init() -> void:
	name = "Landscape"
	for iz in SIDE + 1:
		for ix in SIDE + 1:
			_heights.append(_hill(CORNER + Vector2(ix, iz) * CELL))
	add_child(_build_sun())
	var env := WorldEnvironment.new()
	env.environment = environment()
	add_child(env)
	ground = _build_ground()
	add_child(ground)


static func _hill(p: Vector2) -> float:
	var r := Map.FARM_FENCE.grow(FLAT)
	var d := Vector2(maxf(maxf(r.position.x - p.x, p.x - r.end.x), 0.0), maxf(maxf(r.position.y - p.y, p.y - r.end.y), 0.0)).length()
	return (sin(p.x * 0.031) * cos(p.y * 0.027 + 1.0) * 0.5 + 0.55) * HILL * smoothstep(0.0, 90.0, d)


## Height of the drawn ground at world x, z.
func height(p: Vector2) -> float:
	var g := (p - CORNER) / CELL
	var ix := clampi(floori(g.x), 0, SIDE - 1)
	var iz := clampi(floori(g.y), 0, SIDE - 1)
	var f := Vector2(clampf(g.x - ix, 0.0, 1.0), clampf(g.y - iz, 0.0, 1.0))
	var a := _heights[iz * (SIDE + 1) + ix]
	var b := _heights[iz * (SIDE + 1) + ix + 1]
	var c := _heights[(iz + 1) * (SIDE + 1) + ix]
	var d := _heights[(iz + 1) * (SIDE + 1) + ix + 1]
	if f.x + f.y <= 1.0:
		return a + (b - a) * f.x + (c - a) * f.y
	return d + (c - d) * (1.0 - f.x) + (b - d) * (1.0 - f.y)


static func build_sun() -> DirectionalLight3D:
	var s := DirectionalLight3D.new()
	s.rotation_degrees = SUN_TURN
	s.light_color = SUN_COLOR
	s.light_energy = SUN_ENERGY
	s.shadow_enabled = true
	s.shadow_blur = 1.2
	s.shadow_bias = 0.06
	s.shadow_normal_bias = 2.2      # less draws fine dark lines on the horse's chest
	return s


func _build_sun() -> DirectionalLight3D:
	sun = build_sun()
	return sun


static func environment() -> Environment:
	var e := Environment.new()
	var m := ShaderMaterial.new()
	m.shader = SKY
	m.set_shader_parameter("noise", Materials.texture("clouds"))
	e.sky = Sky.new()
	e.sky.sky_material = m
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.85
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 4.0
	e.fog_enabled = true
	e.fog_light_color = Color(0.72, 0.82, 0.90)
	e.fog_density = 0.0022
	e.fog_sky_affect = 0.0
	e.adjustment_enabled = true
	e.adjustment_saturation = 0.96
	e.adjustment_contrast = 1.04
	return e


func _build_ground() -> MeshInstance3D:
	var pts := PackedVector3Array()
	var normals := PackedVector3Array()
	var idx := PackedInt32Array()
	for iz in SIDE + 1:
		for ix in SIDE + 1:
			var p := CORNER + Vector2(ix, iz) * CELL
			pts.append(Vector3(p.x, _heights[iz * (SIDE + 1) + ix], p.y))
			var dx := _hill(p + Vector2(1, 0)) - _hill(p - Vector2(1, 0))
			var dz := _hill(p + Vector2(0, 1)) - _hill(p - Vector2(0, 1))
			normals.append(Vector3(-dx, 2.0, -dz).normalized())
	for iz in SIDE:
		for ix in SIDE:
			var a := iz * (SIDE + 1) + ix
			idx.append_array([a, a + 1, a + SIDE + 1, a + 1, a + SIDE + 2, a + SIDE + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var m := ShaderMaterial.new()
	m.shader = GROUND
	m.set_shader_parameter("grass_c", load("res://assets/textures/Grass005_Color.jpg"))
	m.set_shader_parameter("sand_c", load("res://assets/textures/Ground054_Color.jpg"))
	m.set_shader_parameter("noise", Materials.texture("noise"))
	var area := Map.FARM_FENCE
	m.set_shader_parameter("mask", ImageTexture.create_from_image(_mask(area)))
	m.set_shader_parameter("area", Vector4(area.position.x, area.position.y, area.size.x, area.size.y))
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Where the sand (red) and the trodden earth (green) lie: the arena, the yard, the paths and the meadow track.
func _mask(area: Rect2) -> Image:
	var img := Image.create(MASK_SIZE, MASK_SIZE, false, Image.FORMAT_RGB8)
	var k := Vector2(MASK_SIZE, MASK_SIZE) / area.size
	var put := func(r: Rect2, c: Color) -> void:
		img.fill_rect(Rect2i(Vector2i((r.position - area.position) * k), Vector2i(r.size * k)), c)
	var earth := Color(0, 1, 0)
	for x in [Rect2(-23, 0.6, 12.5, 6.6), Rect2(-3.2, -13.6, 8.6, 2.4)]:
		put.call(x, earth)
	for place in Map.ROUTE:
		var pts := Map.route(Map.SPOT[place], place, place, Map.SPOT[place])
		_path(put, pts, 0.7, earth)
	var track := []
	for i in 58:
		track.append(Map.track_point("meadow", i * 2.0)[0])
	_path(put, track, 0.9, earth)
	put.call(Map.ARENA_FENCE, Color(1, 0, 0))
	img.resize(MASK_SIZE / 2, MASK_SIZE / 2, Image.INTERPOLATE_BILINEAR)
	return img


func _path(put: Callable, pts: Array, half: float, c: Color) -> void:
	var total := Map.length(pts)
	var d := 0.0
	while d < total:
		put.call(Rect2(Map.along(pts, d)[0] - Vector2(half, half), Vector2(half, half) * 2.0), c)
		d += 0.4
