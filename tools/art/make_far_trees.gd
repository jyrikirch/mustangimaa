extends Node3D
## Takes the pictures of the far trees: every tree model from eight sides in the game's own light, into
## assets/models/far/. Needs a screen: godot --path . res://tools/art/make_far_trees.tscn, then --import.
## The results are committed; run it again only when a tree model, its material or the light changes.

const Landscape = preload("res://src/game/landscape.gd")
const Materials = preload("res://src/game/materials.gd")
const Plants = preload("res://src/game/plants.gd")
const OUT := "res://assets/models/far/%s.webp"
const CELL := 384


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/models/far")
	for kind in Plants.TREES:
		for model in Plants.TREES[kind]:
			await _tree(model)
	print("far trees drawn")
	get_tree().quit()


func _tree(model: String) -> void:
	var mesh := Materials.dressed(Plants.NATURE + model, Materials.plant)
	var side := Plants.picture_size(mesh)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_8X
	vp.size = Vector2i(CELL, CELL)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	vp.add_child(mi)
	var sun := Landscape.build_sun()
	sun.directional_shadow_max_distance = 70.0
	vp.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Landscape.environment()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR    # the game's own picture does this once
	env.environment.fog_enabled = false
	env.environment.adjustment_enabled = false
	vp.add_child(env)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = side
	cam.far = 80.0
	vp.add_child(cam)
	var sheet := Image.create(CELL * 4, CELL * 2, false, Image.FORMAT_RGBA8)
	for i in 8:
		var a := TAU * i / 8.0
		cam.position = Vector3(sin(a) * 25.0, side / 2.0, cos(a) * 25.0)
		cam.rotation = Vector3(0, a, 0)
		for f in 4:
			await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(_straight(img), Rect2i(0, 0, CELL, CELL), Vector2i((i % 4) * CELL, (i / 4) * CELL))
	sheet.fix_alpha_edges()
	sheet.save_webp(OUT % model.get_basename(), true, 0.88)
	print(model)
	vp.queue_free()


## The picture is blended with black at its edges; this takes the black out again.
func _straight(img: Image) -> Image:
	for y in CELL:
		for x in CELL:
			var c := img.get_pixel(x, y)
			if c.a > 0.0 and c.a < 1.0:
				img.set_pixel(x, y, Color(minf(c.r / c.a, 1.0), minf(c.g / c.a, 1.0), minf(c.b / c.a, 1.0), c.a))
	return img
