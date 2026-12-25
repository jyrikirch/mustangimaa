extends "res://tests/acceptance/game/scene_suite.gd"
## FR-034 graphics quality (with FR-026 AC-3) and FR-035 the menu panel. The settings of the 3D picture are read from the
## window, the sun and the scenery; how it looks is in the display run and the picture set (NFR-015).

const LEVELS := ["low", "medium", "high"]
const SAME := ["building", "stall_box", "water", "fence", "gate", "tree_birch", "tree_broadleaf", "tree_conifer", "bush", "rock",
	"start", "finish", "ground"]


func define() -> void:
	test("FR-026 / AC-3 and FR-034 / AC-1: quality changes at once; models, animations, ground, sky and horse and rider shadows stay the same", "t_034_ac1")
	test("FR-034 / AC-2 and AC-3: each level is sharper; shadows, smoothing and grass never drop; high is full size and smoothed, low has at most half the grass", "t_034_ac2")
	test("FR-034 / AC-4: menus and texts are drawn at full screen resolution on every level", "t_034_ac4")
	test("FR-034 / AC-5: the same ride gives the same time, faults and stars on every level", "t_034_ac5")
	test("FR-035 / AC-1: the farm panel takes at most a quarter of the width and shows all bars and buttons without scrolling, in every letter case", "t_035_ac1")
	test("FR-035 / AC-2: the panel covers neither the character nor the ridden or groomed horse", "t_035_ac2")
	test("FR-035 / AC-4: text over the 3D view has an outline or background with contrast 4.5:1", "t_035_ac4")
	# Last, because it throws the shared game away.
	test("FR-035 / AC-3: the button Alustame! is fully visible without scrolling when creating a player", "t_035_ac3")


func _change(key: String, value) -> void:
	open_settings(core)
	await step(0.05)
	expect(core.set_setting(key, value), "setting %s = %s refused" % [key, value])
	core.close_settings()
	for i in 3:
		await step(0.05)


func _grass() -> int:
	var n := 0
	for g in thing_nodes("grass"):
		if g is MultiMeshInstance3D:
			var mm: MultiMesh = g.multimesh
			n += mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
		else:
			n += 1
	return n


func _sun() -> DirectionalLight3D:
	var suns := in_world("DirectionalLight3D").filter(func(l): return l.is_visible_in_tree())
	return suns[0] if not suns.is_empty() else null


func _meshes(node: Node) -> Array:
	return Body.drawn(node).map(func(g): return Body.mesh_of(g))


func _look_of_world() -> Dictionary:
	var out := {}
	for kind in SAME:
		var all := []
		for t in things(kind):
			all.append("%s@%s" % [thing_box(t).size.snapped(Vector3.ONE * 0.01), t["transform"].origin.snapped(Vector3.ONE * 0.01)])
		all.sort()
		out[kind] = all
	out["horse"] = _meshes(world.horse_node(core.selected_horse()))
	out["rider"] = _meshes(world.rider())
	out["obstacles"] = world.obstacles("pony").size()
	var env := in_world("WorldEnvironment")
	out["sky"] = env[0].environment.sky if not env.is_empty() else null
	out["ground pictures"] = thing_nodes("ground").map(func(n): return Body.drawn(n).map(func(g): return Body.materials_of(g).any(Body.textured)))
	return out


func t_034_ac1():
	if not await fresh() or not offers(["horse_node", "rider", "scenery", "obstacles"]) or not await start_ride("pony"):
		return done()
	var first := {}
	var sharp := {}
	var trot := {}
	var b := horse_body()
	if b == null:
		return done()
	for level in LEVELS:
		await _change("graphics_quality", level)
		sharp[level] = tree().root.scaling_3d_scale
		var now := _look_of_world()
		if first.is_empty():
			first = now
			for kind in SAME:
				expect(not now[kind].is_empty(), "there is no %s" % kind)
		for k in first:
			expect(now[k] == first[k], "level %s changes: %s" % [level, k])
		expect(_sun() != null and _sun().shadow_enabled, "%s: no shadows" % level)
		for who in {"horse": 0, "rider": 0}:
			var node: Node = world.horse_node(core.selected_horse()) if who == "horse" else world.rider()
			expect(Body.drawn(node).any(func(g): return g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF), "%s: the %s has no shadow" % [level, who])
		await start_ride("pony")
		set_gait("trot")
		await steps(0.6)
		trot[level] = await record_legs(b, 0.8)
	for p in trot["low"]:
		if not expect(distance_to_gait(p, trot["high"]) < 0.12, "the legs do not go through the same trot on low as on high"):
			break
	expect(sharp["low"] != sharp["high"], "changing the quality in the settings changes nothing in the picture")
	await _change("graphics_quality", "medium")
	return done()


func t_034_ac2():
	if not await fresh() or not offers(["scenery", "shadow_size"]):
		return done()
	var q := {}
	for level in LEVELS:
		await _change("graphics_quality", level)
		var vp := tree().root
		var sun := _sun()
		if not expect(sun != null, "there is no sun"):
			return done()
		q[level] = {"scale": vp.scaling_3d_scale, "msaa": int(vp.msaa_3d), "smooth": int(vp.msaa_3d) + int(vp.screen_space_aa) + int(vp.use_taa),
			"shadow size": world.shadow_size(), "shadow distance": sun.directional_shadow_max_distance, "grass": _grass()}
	for pair in [["low", "medium"], ["medium", "high"]]:
		var a: Dictionary = q[pair[0]]
		var b: Dictionary = q[pair[1]]
		expect(b["scale"] > a["scale"] + 0.01, "%s is not sharper than %s (%s, %s)" % [pair[1], pair[0], b["scale"], a["scale"]])
		for k in ["msaa", "smooth", "shadow size", "shadow distance", "grass"]:
			expect(b[k] >= a[k], "%s has less %s than %s (%s, %s)" % [pair[1], k, pair[0], b[k], a[k]])
	expect(is_equal_approx(q["high"]["scale"], 1.0), "high must draw the 3D picture at full resolution, it is %s" % q["high"]["scale"])
	expect(q["high"]["smooth"] > 0, "high must smooth the edges")
	expect(q["low"]["smooth"] == 0, "low must not smooth edges")
	expect(q["high"]["grass"] > 0 and q["low"]["grass"] > 0 and q["low"]["grass"] * 2 <= q["high"]["grass"],
		"low may have at most half of high's grass (%d and %d tufts)" % [q["low"]["grass"], q["high"]["grass"]])
	await _change("graphics_quality", "medium")
	return done()


func t_034_ac4():
	if not await fresh() or not offers(["menu_panel"]):
		return done()
	for level in LEVELS:
		await _change("graphics_quality", level)
		var panel: Control = ui.menu_panel()
		if not expect(panel is Control and panel.is_visible_in_tree(), "no farm panel"):
			return done()
		expect(panel.get_viewport() == tree().root, "%s: the menu is not drawn straight into the window" % level)
		expect_eq(tree().root.size, SCREEN, "%s: window size" % level)
		var on_screen: Transform2D = panel.get_viewport().get_screen_transform() * panel.get_global_transform_with_canvas()
		expect(on_screen.get_scale().is_equal_approx(Vector2.ONE), "%s: the menu is scaled by %s" % [level, on_screen.get_scale()])
	await _change("graphics_quality", "medium")
	return done()


func t_034_ac5():
	if not await fresh() or not offers(["scenery"]):
		return done()
	var results := []
	for level in ["low", "high"]:
		await _change("graphics_quality", level)
		if not await start_ride("pony"):
			return done()
		var jumped := -1
		for i in 2000:
			var st: Dictionary = core.ride_state()
			if not st["on_course"]:
				break
			steer(st)
			# The third jump is pressed too early on purpose, so faults are compared too.
			var at := 0.5 if st["obstacles_cleared"] == 2 else 0.0
			if jumped != st["obstacles_cleared"] and float(st["takeoff_in"]) <= at:
				core.ride_input("jump")
				jumped = st["obstacles_cleared"]
			tick(1.0 / 30.0)
		var r: Dictionary = core.last_ride_result()
		if not expect(not r.is_empty(), "%s: no result" % level):
			return done()
		results.append([r["time"], r["faults"], r["stars"]])
		await _back_to_farm()
	expect(results[0] == results[1], "the same ride gave %s on low and %s on high" % [results[0], results[1]])
	await _change("graphics_quality", "medium")
	return done()


func _back_to_farm() -> void:
	core.dismount()
	await step(0.05)


# ---------------------------------------------------------------- FR-035

func _controls(root: Node) -> Array:
	var wanted := func(c) -> bool: return c is BaseButton or c is LineEdit or c is Range and not (c is ScrollBar)
	return root.find_children("*", "Control", true, false).filter(func(c): return c.is_visible_in_tree() and wanted.call(c))


## Fully on the screen and not cut off by a scroll area or another clipping parent.
func _in_view(c: Control) -> bool:
	var r := c.get_global_rect()
	var limits := [Rect2(Vector2.ZERO, SCREEN)]
	var p := c.get_parent()
	while p is Control:
		if p is ScrollContainer or p.clip_contents:
			limits.append(p.get_global_rect())
		p = p.get_parent()
	return r.size.x > 1.0 and r.size.y > 1.0 and limits.all(func(l): return l.grow(1.0).encloses(r))


func t_035_ac1():
	for age in ["5-6", "7-9"]:
		if not await fresh(age) or not offers(["menu_panel"]):
			return done()
		for place in PLACES:
			if not await with_horse_at(place):
				return done()
			for letters in ["upper", "lower", "cursive"]:
				await _change("letter_case", letters)
				var who := "%s, %s, ages %s" % [place, letters, age]
				var panel: Control = ui.menu_panel()
				if not expect(panel is Control and panel.is_visible_in_tree(), "%s: no farm panel" % who):
					return done()
				var r := panel.get_global_rect()
				expect(r.size.x <= SCREEN.x / 4.0 + 0.5, "%s: the panel is %d pixels wide, a quarter is 480" % [who, r.size.x])
				expect(Rect2(Vector2.ZERO, SCREEN).encloses(r), "%s: the panel leaves the screen: %s" % [who, r])
				var all := _controls(panel)
				expect(all.filter(func(c): return c is Range).size() == 5, "%s: five bars expected" % who)
				expect(all.filter(func(c): return c is BaseButton).size() >= (8 if place == "stall" else 3), "%s: buttons are missing" % who)
				var hidden := all.filter(func(c): return not _in_view(c))
				expect(hidden.is_empty(), "%s: not fully visible without scrolling: %s" % [who,
					hidden.map(func(c): return c.text if c is Button and c.text != "" else c.get_class())])
				for c in all:
					if c is BaseButton:
						expect(c.size.x >= 48.0 and c.size.y >= 48.0, "%s: a button of %s pixels, at least 48 × 48 needed" % [who, c.size])
					if c is Button and c.text != "":
						expect(c.get_theme_font_size("font_size") >= 24, "%s: %s has letters under 24 pixels" % [who, c.text])
			await _change("letter_case", "lower")
			if has_problems():
				return done()
	return done()


func _covered(b: Body, bones: Array, what: String) -> void:
	var panel: Control = ui.menu_panel()
	var cam: Camera3D = world.camera()
	if not expect(panel is Control, "no menu panel"):
		return
	var r := panel.get_global_rect() if panel.is_visible_in_tree() else Rect2()
	var under := []
	for n in bones:
		var p := b.bone(n)
		if not expect(not cam.is_position_behind(p), "%s: the camera does not look at it" % what):
			return
		var at := cam.unproject_position(p)
		expect(Rect2(Vector2.ZERO, SCREEN).grow(200.0).has_point(at), "%s: it is out of the picture" % what)
		if r.has_point(at):
			under.append(n)
	expect(under.is_empty(), "%s: the panel covers %s" % [what, under])


func t_035_ac2():
	if not await fresh() or not offers(["menu_panel", "horse_node", "rider"]):
		return done()
	for place in PLACES:
		if not await with_horse_at(place):
			return done()
		await steps(3.0, 0.05)
		var b := human_body(world.player(), "the walking character")
		if b == null:
			return done()
		_covered(b, HUMAN_BONES, "character in %s" % place)
	_to_stall()
	await steps(1.0, 0.1)
	var brush: String = core.text("care.brush")
	var named := func(x) -> bool: return x.text == brush or x.tooltip_text == brush or str(x.get_meta("fid", "")).begins_with("care.brush")
	var hit := ui.find_children("*", "Button", true, false).filter(func(x): return x.is_visible_in_tree() and named.call(x))
	if expect(not hit.is_empty(), "no brushing button in the stall"):
		hit[0].pressed.emit()
		await steps(3.0, 0.05)
		var h := horse_body()
		if h != null:
			_covered(h, HORSE_BONES, "horse being brushed")
	for i in 300:
		if core.care_stroke(true) >= 1.0:
			break
	if not await fresh() or not await start_ride("pony"):
		return done()
	set_gait("trot")
	await steps(2.0, 0.05)
	var horse := horse_body()
	var r := human_body(world.rider(), "the rider")
	if horse != null and r != null:
		_covered(horse, HORSE_BONES, "ridden horse")
		_covered(r, HUMAN_BONES, "rider")
	return done()


func t_035_ac3():
	if not await fresh():
		return done()
	core.pause()
	core.pause_select("switch_player")
	await step(0.1)
	expect(core.begin_new_profile(), "no new player possible")
	for i in 4:
		await step(0.05)
	var label: String = core.text("create.start")
	var hit := ui.find_children("*", "Button", true, false).filter(func(x): return x.text == label and x.is_visible_in_tree())
	if expect(hit.size() == 1, "one button %s expected" % label):
		expect(_in_view(hit[0]), "the button %s is not fully visible without scrolling (%s)" % [label, hit[0].get_global_rect()])
	close_game()     # the half-made player has no way back to the start screen
	return done()


func t_035_ac4():
	if not await fresh():
		return done()
	expect(core.begin_care("brush"), "brushing refused")
	for i in 300:
		if core.care_stroke(true) >= 1.0:
			break
	await steps(0.3, 0.1)
	var labels := ui.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree() and l.text != "" and not _on_panel(l))
	expect(not labels.is_empty(), "the praise is not shown over the 3D view")
	for l in labels:
		var c: Color = l.get_theme_color("font_color") * l.modulate
		var best := 0.0
		if l.get_theme_constant("outline_size") >= 4:
			best = Body.contrast(c, l.get_theme_color("font_outline_color"))
		var box: StyleBox = l.get_theme_stylebox("normal")
		if box is StyleBoxFlat and box.bg_color.a >= 0.85:
			best = maxf(best, Body.contrast(c, box.bg_color))
		expect(best >= 4.5, "\"%s\" has contrast %.1f to its outline or background, 4.5 needed" % [l.text, best])
	return done()


## Inside a panel with its own, nearly opaque background.
func _on_panel(l: Control) -> bool:
	var p := l.get_parent()
	while p is Control:
		if p is PanelContainer or p is Panel:
			var s: StyleBox = p.get_theme_stylebox("panel")
			if s is StyleBoxFlat and s.bg_color.a >= 0.85:
				return true
		p = p.get_parent()
	return false
