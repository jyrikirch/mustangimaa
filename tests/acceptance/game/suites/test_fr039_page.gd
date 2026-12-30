extends "res://tests/acceptance/game/suites/test_ui_everywhere.gd"
## FR-039: the page "Graafika täpsemalt" as the parent sees and uses it. A choice is found by the group it is in: buttons with
## toggle_mode that have the same parent (README, "The graphics page").

const HALF := 960.0
const TEXTS := {"graphics_quality": {"low": "gq.low", "medium": "gq.medium", "high": "gq.high", "custom": "gq.custom"},
	"shadows": {"off": "shadows.off", "low": "shadows.low", "medium": "shadows.medium", "high": "shadows.high"},
	"smoothing": {0: "smoothing.0", 2: "smoothing.2", 4: "smoothing.4"},
	"grass": {"low": "grass.low", "medium": "grass.medium", "high": "grass.high"},
	"fullscreen": {true: "settings.on", false: "settings.off"}}


func define() -> void:
	test("FR-039 / AC-1 on screen: the page opens from the settings with mouse, keyboard and gamepad, shows the values of the level that holds, and leads back", "t_open")
	test("FR-039 / AC-2 and AC-4 on screen: a click on a part changes it in the picture and makes the level \"oma\"; a click on a level sets everything again", "t_choose")
	test("FR-039 / AC-5 on screen: with full screen on no window size can be chosen and the page says why; with it off the sizes that fit are offered", "t_window_sizes")
	test("FR-039 / AC-8 on screen: over the farm and over a ride the page takes at most half the width, everything fits without scrolling, and the rest of the picture is clear", "t_layout")
	test("FR-039 / AC-9 on screen: with read-aloud on a choice says its name when it gets the focus, and no pixels", "t_aloud")


# ---------------------------------------------------------------- reading the page

func _title(part: String, value) -> String:
	if part == "resolution":
		return "%d %% · %d × %d" % [value, roundi(SCREEN.x * value / 100.0), roundi(SCREEN.y * value / 100.0)]
	if part == "window_size":
		return norm(core.text("window." + value)) + " · " + value.replace("x", " × ")
	return norm(core.text(TEXTS[part][value]))


func _values(part: String) -> Array:
	if part == "resolution":
		return RESOLUTIONS
	return core.graphics_options()["window_size"] if part == "window_size" else TEXTS[part].keys()


## The buttons of one question: {value: button}, or {} when they are not on the page.
func _group(part: String) -> Dictionary:
	var by := {}
	for b in ui.menu_panel().find_children("*", "BaseButton", true, false):
		if b.is_visible_in_tree() and not b.is_queued_for_deletion() and b.toggle_mode:
			by.get_or_add(b.get_parent(), []).append(b)
	var want := _values(part).map(func(v): return _title(part, v).to_upper())
	for p in by:
		var names: Array = by[p].map(func(b): return name_of(b).to_upper())
		if names.size() == want.size() and want.all(func(n): return names.has(n)):
			var out := {}
			for i in want.size():
				out[_values(part)[i]] = by[p][names.find(want[i])]
			return out
	return {}


func _on_page(part: String, where: String) -> Dictionary:
	var g := _group(part)
	expect(not g.is_empty(), "%s: no group of choices %s; the buttons are %s" % [where, _values(part).map(func(v): return _title(part, v)), buttons().map(name_of)])
	return g


## What is shown as taken for every part of the picture and the level.
func _taken_on_page(where: String) -> Dictionary:
	var out := {}
	for part in ["graphics_quality"] + PARTS:
		var g := _on_page(part, where)
		out[part] = g.keys().filter(func(v): return g[v].button_pressed)
	return out


func _expect_taken(level: String, parts: Dictionary, where: String) -> void:
	var want := {"graphics_quality": [level]}
	for p in PARTS:
		want[p] = [parts[p]]
	expect_eq(_taken_on_page(where), want, "%s: shown as chosen" % where)


## A new player's settings, and the page.
func _open_page(opts := {}, age := "7-9") -> String:
	var id := await guest("Anu", opts, age)
	if not _offers("open_graphics"):
		return ""
	open_settings(core)
	core.set_setting("graphics_quality", "medium")
	expect(core.open_graphics(), "the page does not open")
	await steps(0.1, 0.05)
	return id


func _close_page(id: String) -> void:
	core.close_graphics()
	core.set_setting("fullscreen", true)
	core.set_setting("graphics_quality", "medium")
	core.close_settings()
	await step(0.05)
	await remove_guest(id)


func _pick(part: String, value, where: String) -> void:
	var g := _on_page(part, where)
	if not g.is_empty():
		await click(g[value])
		await steps(0.4, 0.05)


# ---------------------------------------------------------------- the tests

func t_open():
	var id := await guest("Anu", {}, "7-9")
	if not _offers("open_graphics"):
		return done()
	var ways := [["mouse", "Tagasi"], ["keyboard", "Esc"], ["gamepad", "B"]]
	for i in 3:
		var level: String = LEVEL_PARTS.keys()[i]
		open_settings(core)
		core.set_setting("graphics_quality", level)
		await steps(0.1, 0.05)
		var row := _group("graphics_quality")
		expect(not row.is_empty() and row.get(level) != null and row[level].button_pressed, "the settings show no row Madal, Keskmine, Kõrge, Oma with %s chosen" % level)
		var name: String = core.text("settings.graphics_more")
		if ways[i][0] == "mouse":
			await press_button(name, "settings")
		else:
			await _choose(ways[i][0], name, "settings")
		if not expect_eq(core.screen(), "graphics", "%s: the screen after \"%s\"" % [ways[i][0], name]):
			return done()
		_expect_taken(level, LEVEL_PARTS[level], "the page at %s" % level)
		match ways[i][1]:
			"Tagasi":
				await press_button(core.text("common.back"), "graphics")
			"Esc":
				await press_key(KEY_ESCAPE)
			_:
				pad(JOY_BUTTON_B, true)
				pad(JOY_BUTTON_B, false)
		await step(0.05)
		expect_eq(core.screen(), "settings", "the screen after %s on the page" % ways[i][1])
		core.close_settings()
		await step(0.05)
	open_settings(core)
	core.set_setting("graphics_quality", "medium")
	core.close_settings()
	await remove_guest(id)
	return done()


func t_choose():
	var id := await _open_page()
	if id == "":
		return done()
	var now: Dictionary = LEVEL_PARTS["medium"].duplicate()
	for c in [["resolution", 50], ["resolution", RESOLUTIONS[-1]], ["resolution", 75], ["shadows", "off"], ["smoothing", 2], ["grass", "high"]]:
		await _pick(c[0], c[1], "graphics")
		now[c[0]] = c[1]
		var who := "%s = %s" % c
		_expect_taken("custom", now, who)
		expect_near(tree().root.scaling_3d_scale, now["resolution"] / 100.0, 0.0005, "%s: the 3D picture" % who)
		expect_eq(tree().root.msaa_3d, {0: Viewport.MSAA_DISABLED, 2: Viewport.MSAA_2X, 4: Viewport.MSAA_4X}[now["smoothing"]], "%s: the smoothing of the picture" % who)
	for level in ["low", "custom", "high", "custom", "medium"]:
		await _pick("graphics_quality", level, "graphics")
		var want: Dictionary = now if level == "custom" else LEVEL_PARTS[level]
		_expect_taken(level, want, "after %s" % core.text("gq." + level))
		expect_near(tree().root.scaling_3d_scale, want["resolution"] / 100.0, 0.0005, "after %s: the 3D picture" % core.text("gq." + level))
	core.close_graphics()
	await steps(0.1, 0.05)
	await _pick("graphics_quality", "custom", "settings")
	expect_eq(core.settings()["graphics_quality"], "custom", "after Oma in the settings: the level")
	expect_near(tree().root.scaling_3d_scale, now["resolution"] / 100.0, 0.0005, "after Oma in the settings: the 3D picture")
	await _close_page(id)
	return done()


func t_window_sizes():
	var id := await _open_page()
	if id == "":
		return done()
	var is_size := func(b) -> bool:
		return WINDOW_SIZES.any(func(w): return name_of(b).to_upper().begins_with(norm(core.text("window." + w)).to_upper() + " · "))
	var free := func() -> Array:
		return ui.menu_panel().find_children("*", "BaseButton", true, false).filter(func(b): return b.is_visible_in_tree() and not b.is_queued_for_deletion() and not b.disabled and is_size.call(b))
	expect(free.call().is_empty(), "with full screen on these can be pressed: %s" % [free.call().map(name_of)])
	expect(reads(core.text("graphics.window_note")), "the page does not say that the size is for playing in a window; it shows %s" % [words()])
	await _pick("fullscreen", false, "graphics")
	expect_eq(core.settings()["fullscreen"], false, "full screen after Väljas")
	var offered: Array = core.graphics_options()["window_size"]
	expect_eq(free.call().size(), offered.size(), "window sizes that can be pressed")
	for w in offered:
		await _pick("window_size", w, "graphics")
		expect_eq(core.settings()["window_size"], w, "after a click on %s" % w)
		var g := _on_page("window_size", "after %s" % w)
		if not g.is_empty():
			expect_eq(g.keys().filter(func(v): return g[v].button_pressed), [w], "shown as chosen after a click on %s" % w)
	await _pick("fullscreen", true, "graphics")
	expect(core.settings()["fullscreen"] and free.call().is_empty(), "after full screen on again a window size can be pressed")
	await _close_page(id)
	return done()


## What lies over the picture beside the page and darkens or covers it.
func _in_the_way(page: Rect2) -> Array:
	var out := []
	for c in main.find_children("*", "CanvasItem", true, false):
		if c is CanvasModulate and c.is_visible_in_tree() and c.color != Color.WHITE:
			out.append("a tint of everything")
		if not c is Control or not c.is_visible_in_tree() or opacity(c) < 0.02 or c.get_viewport() != tree().root:
			continue
		var drawn: bool = own_picture(c) != null or text_of(c) != "" or c is ColorRect and c.color.a > 0.02
		if c is Panel or c is PanelContainer:
			var box: StyleBox = c.get_theme_stylebox("panel")
			drawn = drawn or not (box is StyleBoxEmpty) and not (box is StyleBoxFlat and box.bg_color.a < 0.02)
		if drawn and not page.grow(2.0).encloses(c.get_global_rect()):
			out.append("%s %s" % [c.get_class(), c.get_global_rect()])
	return out


func _light() -> Array:
	var out := [tree().root.disable_3d, world.is_visible_in_tree(), world.camera().current]
	for w in in_world("WorldEnvironment"):
		var e: Environment = w.environment
		out.append_array([e.tonemap_exposure, e.ambient_light_energy, e.background_energy_multiplier, e.adjustment_enabled, e.adjustment_brightness])
	for l in in_world("DirectionalLight3D"):
		out.append_array([l.visible, l.light_energy])
	return out


func t_layout():
	for letters in ["lower", "upper", "cursive"]:
		for behind in ["farm", "ride"]:
			if letters != "lower" and behind == "ride":
				continue
			var id := await guest("Anu", {"letter_case": letters}, "7-9")
			if not _offers("open_graphics"):
				return done()
			if behind == "ride" and not await start_ride("pony"):
				return done()
			core.skip_explanation()
			await steps(6.0, 0.1)      # older messages are gone
			var light := _light()
			open_settings(core)
			core.set_setting("fullscreen", false)      # then the page has the most on it
			core.open_graphics()
			await steps(0.3, 0.05)
			var who := "over the %s, %s" % [behind, letters]
			var page: Rect2 = ui.menu_panel().get_global_rect()
			expect(page.size.x <= HALF + 0.5, "%s: the page is %d pixels wide, half the screen is 960" % [who, page.size.x])
			expect(Rect2(Vector2.ZERO, SCREEN).encloses(page), "%s: the page leaves the screen: %s" % [who, page])
			var hidden: Array = ui.menu_panel().find_children("*", "Control", true, false).filter(func(c): return c.is_visible_in_tree() and (text_of(c) != "" or c is BaseButton) and not in_view(c))
			expect(hidden.is_empty(), "%s: not to be seen without scrolling: %s" % [who, hidden.map(func(c): return name_of(c) if c is BaseButton else text_of(c))])
			for part in ["graphics_quality", "fullscreen", "window_size"] + PARTS:
				_on_page(part, who)
			for title in ["graphics.resolution", "graphics.shadows", "graphics.smoothing", "graphics.grass", "settings.fullscreen", "graphics.window"]:
				expect(reads(core.text(title)), "%s: \"%s\" is not on the page" % [who, core.text(title)])
			var all := " ".join(PackedStringArray(words())).to_lower()
			for word in ["resolutsioon", "varju", "kiire", "hak", core.text("gq.low").to_lower()]:
				expect(all.contains(word), "%s: the advice about speed says nothing with \"%s\"" % [who, word])
			expect(_in_the_way(page).is_empty(), "%s: over the picture beside the page lies %s" % [who, _in_the_way(page)])
			expect_eq(_light(), light, "%s: camera and light with the page open" % who)
			core.set_setting("fullscreen", true)
			core.close_graphics()
			core.close_settings()
			await step(0.05)
			if behind == "ride":
				end_ride_via_pause(core)
				core.dismount()
				_to_stall()
			await remove_guest(id)
	return done()


func t_aloud():
	var id := await _open_page({"read_aloud": true}, "5-6")
	if id == "":
		return done()
	core.set_setting("fullscreen", false)
	await step(0.05)
	core.close_graphics()
	await step(0.05)
	core.open_graphics()      # the page with everything on it
	await steps(0.1, 0.05)
	for part in ["graphics_quality", "fullscreen", "window_size"] + PARTS:
		for v in _on_page(part, "graphics"):
			var b: Control = _group(part)[v]
			await hush()
			tree().root.gui_release_focus()
			b.grab_focus()
			var said := " ".join(PackedStringArray((await listen(8.0, 0.4)).map(func(k): return norm(core.text(k)))))
			var want := [_title(part, v)]
			if part == "resolution":      # the number is a word in its text ("seitsekümmend viis")
				want = ["%d protsenti" % v, norm(core.text("num.%d" % v)) + " protsenti"]
			elif part == "window_size":
				want = [norm(core.text("window." + v))]
			expect(want.any(func(w): return said.to_lower() == w.to_lower()), "\"%s\" with the focus is heard as \"%s\", expected %s" % [name_of(b), said, want])
	tree().root.gui_release_focus()
	await _close_page(id)
	return done()
