extends SceneTree
# UX walk of iteration 15: controls page, graphics page, Tab, held clicks, keyboard and gamepad only, on the delivered exe's data.
var out := ""
var project := ""
var s
const DT := 1.0 / 30.0

func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	project = OS.get_cmdline_user_args()[1]
	_run.call_deferred()

func tick(n: int = 4) -> void:
	for i in n:
		s.step(DT)
		await process_frame

func send(e: InputEvent) -> void:
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func key(code: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		send(e)
		await tick(3)

func pad(b: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		send(e)
		await tick(3)

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	img.save_png(out.path_join(name + ".png"))

func buttons() -> Array:
	return s.ui.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree())

func named(t: String) -> Button:
	for b in buttons():
		if b.text == t or b.tooltip_text == t or str(b.get_meta("fid", "")) == t:
			return b
	for b in buttons():
		for l in b.find_children("*", "Label", true, false):
			if l.text == t:
				return b
	return null

func click(t: String) -> void:
	var b := named(t)
	if b == null:
		print("NO BUTTON ", t, " on ", s.core.screen())
		return
	var at := b.get_global_rect().get_center()
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.button_mask = 1 if down else 0
		e.pressed = down
		e.position = at
		e.global_position = at
		root.push_input(e)
		await tick(5)

func focus() -> String:
	var f := root.gui_get_focus_owner()
	if f == null:
		return "(none)"
	var t := ""
	if f is Button:
		t = f.text if f.text != "" else f.tooltip_text
		if t == "":
			for l in f.find_children("*", "Label", true, false):
				t += l.text + " "
	return "%s[%s]%s" % [f.get_class(), t.strip_edges(), str(f.get_meta("fid", ""))]

func state(label: String) -> void:
	print(label, " screen=", s.core.screen(), " focus=", focus())

func gate() -> void:
	var g: Dictionary = s.core.open_parent_gate()
	s.core.answer_parent_gate(str(g["a"] * g["b"]))
	await tick(8)

func scroll_info(label: String) -> void:
	var sc: ScrollContainer = s.ui._scroll
	print(label, " content=", s.ui._box.get_combined_minimum_size(), " shown=", sc.size, " panel=", s.ui._panel.get_global_rect())

func reach() -> void:
	# every control reachable from the first focus with the arrow keys alone, over the neighbours the engine would use
	var seen := {}
	var todo := [root.gui_get_focus_owner()]
	while not todo.is_empty():
		var c: Control = todo.pop_back()
		if c == null or seen.has(c):
			continue
		seen[c] = true
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			todo.append(c.find_valid_focus_neighbor(side))
	var missed := []
	for c: Control in s.ui._box.find_children("*", "Control", true, false):
		if (c is BaseButton or c is LineEdit or c is Slider) and c.is_visible_in_tree() and c.focus_mode != Control.FOCUS_NONE and not seen.has(c):
			missed.append(c.text if c is Button else c.get_class())
	print("  arrows reach ", seen.size(), " controls, not reached: ", missed)

func _run() -> void:
	s = load(project + "/src/tools/stage.gd").new(root)
	s.main.set_process_unhandled_input(true)
	s.player("5-6")
	await tick(30)
	print("== farm")
	state("farm")
	await key(KEY_TAB); state("after Tab")
	await key(KEY_TAB); state("after Tab again")
	await pad(JOY_BUTTON_Y); state("after pad Y")
	await pad(JOY_BUTTON_Y); state("after pad Y again")
	await key(KEY_TAB); await key(KEY_ESCAPE); state("Esc from menu")
	await shot("pause")
	await click("Juhtimine"); state("click controls from pause")
	await shot("controls_lower")
	scroll_info("controls lower")
	await key(KEY_ESCAPE); state("Esc back")
	print("== keyboard only: pause to controls")
	for i in 6:
		if focus().contains("Juhtimine"):
			break
		await key(KEY_DOWN)
	state("arrowed")
	await key(KEY_ENTER); state("Enter")
	await key(KEY_ENTER); state("Enter again on the page")
	if s.core.screen() == "controls":
		await key(KEY_ESCAPE)
	state("back")
	await pad(JOY_BUTTON_B); state("pad B on pause")
	if s.core.screen() == "pause":
		await pad(JOY_BUTTON_START); state("pad Start on pause")
	await pad(JOY_BUTTON_START); state("pad Start")
	await pad(JOY_BUTTON_DPAD_DOWN); await pad(JOY_BUTTON_A); state("pad down+A")
	await pad(JOY_BUTTON_B); state("pad B")
	await pad(JOY_BUTTON_START); state("pad Start resume")
	print("== start screen")
	s.core.pause(); s.core.pause_select("switch_player"); await tick(10)
	state("start")
	await shot("start")
	await click("Juhtimine"); state("start->controls")
	await click("Tagasi"); state("Tagasi")
	s.core.select_profile(s.core.start_screen()["profiles"][0]["id"]); await tick(10)
	print("== settings and graphics")
	await gate(); state("settings")
	await shot("settings")
	scroll_info("settings")
	for case in ["upper", "cursive"]:
		s.core.set_setting("letter_case", case); s.ui.refresh(0.0, true); await tick(8)
		s.core.close_settings(); s.core.pause(); s.core.pause_select("controls"); await tick(10)
		await shot("controls_" + case); scroll_info("controls " + case)
		s.core.close_controls(); s.core.pause_select("continue"); await tick(5)
		await gate()
		s.core.open_graphics(); await tick(10)
		await shot("graphics_" + case); scroll_info("graphics " + case)
		s.core.close_graphics(); await tick(5)
	s.core.set_setting("letter_case", "lower"); s.ui.refresh(0.0, true); await tick(8)
	await click("Graafika täpsemalt"); state("opened graphics")
	await shot("graphics_full")
	scroll_info("graphics full")
	print("display: ", s.core._machine._ask(), " options: ", s.core.graphics_options())
	reach()
	await click("Väljas"); state("click first Väljas (shadows)")
	print("  settings ", s.core.settings())
	await click("fullscreen|false"); state("fullscreen off")
	await shot("graphics_window")
	scroll_info("graphics window")
	reach()
	await click("gq.low")
	await click("Oma"); state("Oma")
	await click("Madal"); state("Madal")
	print("  ", s.core.picture_parts())
	for i in 5:
		await key(KEY_DOWN)
		state("down")
	await key(KEY_ENTER); state("Enter")
	await key(KEY_ESCAPE); state("Esc to settings")
	await key(KEY_ESCAPE); state("Esc close")
	print("== controls claims while riding, small child")
	s.ride("pony"); await tick(20)
	var st: Dictionary = s.core.ride_state()
	print("on course ", st["on_course"], " gait ", st["gait"])
	await key(KEY_UP); print(" after up: ", s.core.ride_state()["gait"])
	await key(KEY_DOWN); print(" after down: ", s.core.ride_state()["gait"])
	await key(KEY_ESCAPE); state("Esc on ride")
	await shot("pause_ride")
	await click("Juhtimine"); state("controls on ride")
	await click("Tagasi"); state("back")
	s.close()
	quit()
