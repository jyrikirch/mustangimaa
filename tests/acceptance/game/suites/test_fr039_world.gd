extends "res://tests/acceptance/game/suites/test_fr034_fr035_quality_panel.gd"
## FR-039: what the parent's own choices do to the 3D picture. Read from the window, the sun and the scenery like the levels
## (FR-034). With a real screen (README, "The display run") the size of the picture is also measured pixel by pixel, and the window
## itself is looked at.

## Compares the pixel coordinates of the 3D picture itself with a limit: red over it to the right, green over it downwards or upwards.
const RULER := "shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_always, fog_disabled, shadows_disabled;
uniform vec2 edge;
void vertex() { POSITION = vec4(VERTEX.xy, 0.9, 1.0); }
void fragment() { ALBEDO = vec3(step(edge.x, FRAGCOORD.x), step(edge.y, FRAGCOORD.y), 0.0); }"


func define() -> void:
	test("FR-039 / AC-2: each part changes its own part of the 3D picture within 1 s and nothing else", "t_parts")
	test("FR-039 / AC-3 and FR-034 / AC-4: at every resolution the 3D picture has the size named, and menus and texts keep theirs", "t_sizes")
	test("FR-039 / AC-7 and FR-032 / AC-4: with any own choices the world, the animations and the sky are the same; only \"väljas\" takes the shadows away", "t_same_world")
	test("FR-039 / AC-7: the same ride gives the same time, faults and stars with the lightest and the heaviest own choices", "t_same_ride")
	test("FR-039 / AC-5: choosing the size of the window leaves the picture whole; with a real screen the window has that size inside the work area within 1 s", "t_window")


func _ready_for_choices() -> bool:
	return await fresh() and expect(core.has_method("open_graphics"), "NOT IMPLEMENTED: core.gd has no method open_graphics")


func _real_screen() -> bool:
	return DisplayServer.get_name() != "headless"


## Sets several parts through the settings and lets the game go on for less than a second.
func _set_parts(values: Dictionary) -> void:
	open_settings(core)
	for k in values:
		expect(core.set_setting(k, values[k]), "setting %s = %s refused" % [k, values[k]])
	core.close_settings()
	for i in 12:
		await step(0.05)


## The 3D picture as it is drawn now, by the parts a parent can choose.
func _picture() -> Dictionary:
	var vp := tree().root
	var sun := _sun()
	var shade = [world.shadow_size(), sun.directional_shadow_max_distance] if sun != null and sun.shadow_enabled else "none"
	return {"resolution": vp.scaling_3d_scale, "shadows": shade, "smoothing": [vp.msaa_3d, vp.screen_space_aa, vp.use_taa], "grass": _grass()}


func t_parts():
	if not await _ready_for_choices():
		return done()
	var level := {}
	for l in LEVELS:
		await _change("graphics_quality", l)
		level[l] = _picture()
	var smooth := {0: Viewport.MSAA_DISABLED, 2: Viewport.MSAA_2X, 4: Viewport.MSAA_4X}
	for part in PARTS:
		await _change("graphics_quality", "medium")
		var values: Array = {"resolution": RESOLUTIONS, "shadows": ["off", "low", "medium", "high"], "smoothing": [0, 2, 4], "grass": ["low", "medium", "high"]}[part]
		for v in values:
			await _set_parts({part: v})
			var now := _picture()
			var want: Dictionary = level["medium"].duplicate(true)
			match part:
				"resolution": want[part] = v / 100.0
				"shadows": want[part] = "none" if v == "off" else level[v]["shadows"]
				"smoothing": want[part] = [smooth[v], Viewport.SCREEN_SPACE_AA_DISABLED, false]
				"grass": want[part] = level[v]["grass"]
			for k in PARTS:
				var same: bool = absf(now[k] - want[k]) < 0.0005 if k == "resolution" else now[k] == want[k]
				expect(same, "%s = %s: the picture has %s %s, expected %s" % [part, v, k, now[k], want[k]])
	await _change("graphics_quality", "medium")
	return done()


# ---------------------------------------------------------------- the size of the picture

## Whether the 3D picture is really drawn in this size (±1 pixel), seen by its own pixels. Needs a real screen.
func _is_drawn(size: Vector2) -> Array:
	var ruler := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(2, 2)
	ruler.mesh = mesh
	ruler.extra_cull_margin = 16000.0
	ruler.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = RULER
	ruler.material_override = m
	world.camera().add_child(ruler)
	ruler.position = Vector3(0, 0, -2)
	ui.visible = false
	var reached := []
	for limit in [size - Vector2(2, 2), size + Vector2(1, 1)]:
		m.set_shader_parameter("edge", limit)
		for i in 2:
			await tree().process_frame
			await RenderingServer.frame_post_draw
		var img := tree().root.get_texture().get_image()
		var hit := [false, false]
		for x in [0, img.get_width() - 1]:
			for y in [0, img.get_height() - 1]:
				hit[0] = hit[0] or img.get_pixel(x, y).r > 0.5
				hit[1] = hit[1] or img.get_pixel(x, y).g > 0.5
		reached.append(hit)
	ui.visible = true
	ruler.free()
	return reached


func t_sizes():
	if not await _ready_for_choices():
		return done()
	var menu := {}
	for r in RESOLUTIONS:
		if _real_screen() and tree().root.size.x * r > 384000:
			continue      # not offered on this screen
		await _set_parts({"resolution": r})
		var root := tree().root
		var want: Vector2 = Vector2(root.size) * r / 100.0
		expect((Vector2(root.size) * root.scaling_3d_scale - want).abs() <= Vector2.ONE, "%d %%: the 3D picture is %s, expected %s" % [r, Vector2(root.size) * root.scaling_3d_scale, want])
		expect(root.scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR, "%d %%: another way of scaling" % r)
		var panel: Control = ui.menu_panel()
		var on_screen: Transform2D = panel.get_viewport().get_screen_transform() * panel.get_global_transform_with_canvas()
		expect(panel.get_viewport() == root and is_equal_approx(root.content_scale_factor, 1.0), "%d %%: the menu is not drawn straight into the window" % r)
		var now := [on_screen, panel.get_global_rect()]
		if menu.is_empty():
			menu["first"] = now
			expect(_real_screen() or on_screen.get_scale().is_equal_approx(Vector2.ONE), "%d %%: the menu is scaled by %s" % [r, on_screen.get_scale()])
		expect(now == menu["first"], "%d %%: the menu has another size: %s, before %s" % [r, now, menu["first"]])
		if _real_screen():
			var seen := await _is_drawn(want)
			expect(seen == [[true, true], [false, false]], "%d %%: the pixels of the 3D picture do not end at %s (reached and passed: %s); README, \"Above 100 %%\"" % [r, want, seen])
	await _change("graphics_quality", "medium")
	return done()


# ---------------------------------------------------------------- the same world

const LIGHTEST := {"resolution": 50, "shadows": "off", "smoothing": 0, "grass": "low"}
const HEAVIEST := {"resolution": 100, "shadows": "high", "smoothing": 4, "grass": "high"}


func t_same_world():
	if not await _ready_for_choices() or not await start_ride("pony"):
		return done()
	var b := horse_body()
	if b == null:
		return done()
	var first := {}
	var trot := []
	for choices in [{}, LIGHTEST, HEAVIEST, {"shadows": "low", "grass": "low", "resolution": 150 if RESOLUTIONS.has(150) else 75}]:
		if not choices.is_empty():
			await _set_parts(choices)
		var now := _look_of_world()
		if first.is_empty():
			first = now
		for k in first:
			expect(now[k] == first[k], "own choices %s change: %s" % [choices, k])
		var off: bool = choices.get("shadows", "") == "off"
		expect(_sun() != null and _sun().shadow_enabled == not off, "own choices %s: the shadows are %s" % [choices, "on" if off else "off"])
		for node in [world.horse_node(core.selected_horse()), world.rider()]:
			expect(off or Body.drawn(node).any(func(g): return g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF), "own choices %s: horse or rider has no shadow" % choices)
		if choices == LIGHTEST or choices == HEAVIEST:
			await start_ride("pony")
			set_gait("trot")
			await steps(0.6)
			trot.append(await record_legs(b, 0.8))
	for p in trot[0]:
		if not expect(distance_to_gait(p, trot[1]) < 0.12, "the legs do not go through the same trot with the lightest choices"):
			break
	await _change("graphics_quality", "medium")
	return done()


func t_same_ride():
	if not await _ready_for_choices():
		return done()
	var results := []
	for choices in [LIGHTEST, HEAVIEST]:
		await _set_parts(choices)
		if not await start_ride("pony"):
			return done()
		var jumped := -1
		for i in 2000:
			var st: Dictionary = core.ride_state()
			if not st["on_course"]:
				break
			steer(st)
			var at := 0.5 if st["obstacles_cleared"] == 2 else 0.0      # one fault, so faults are compared too
			if jumped != st["obstacles_cleared"] and float(st["takeoff_in"]) <= at:
				core.ride_input("jump")
				jumped = st["obstacles_cleared"]
			tick(1.0 / 30.0)
		var r: Dictionary = core.last_ride_result()
		if not expect(not r.is_empty(), "%s: no result" % choices):
			return done()
		results.append([r["time"], r["faults"], r["stars"]])
		await _back_to_farm()
	expect(results[0] == results[1], "the same ride gave %s with the lightest choices and %s with the heaviest" % results)
	await _change("graphics_quality", "medium")
	return done()


# ---------------------------------------------------------------- the window

func t_window():
	if not await _ready_for_choices():
		return done()
	await _set_parts({"fullscreen": false})
	for w in core.graphics_options()["window_size"]:
		await _set_parts({"window_size": w})
		expect(core.window_rect().has_area(), "%s: window_rect() is empty" % w)
		if _real_screen():
			var outer := Rect2i(DisplayServer.window_get_position_with_decorations(), DisplayServer.window_get_size_with_decorations())
			var area := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
			expect_eq(DisplayServer.window_get_mode(), DisplayServer.WINDOW_MODE_WINDOWED, "%s: the kind of window" % w)
			expect_eq(DisplayServer.window_get_size(), core.window_rect().size, "%s: the contents of the window" % w)
			expect(area.encloses(outer), "%s: the window %s leaves the work area %s" % [w, outer, area])
		else:
			expect_eq(tree().root.size, SCREEN, "%s: without a screen the window of the tests is left alone; its size" % w)
	await _set_parts({"fullscreen": true})
	if _real_screen():
		await steps(0.5)
		expect_eq(DisplayServer.window_get_mode(), DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN, "the kind of window with full screen on")
	return done()
