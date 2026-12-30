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
	s.player("7-9")
	await tick(30)
	await gate()
	s.core.set_setting("read_aloud", true)
	s.core.open_graphics(); await tick(10)
	print("speaking on graphics open ", s.core.speaking())
	named("settings.fullscreen|true").grab_focus(); await tick(3)
	await key(KEY_RIGHT); state("right")
	await key(KEY_ENTER); state("Enter fullscreen off")
	await tick(10)
	await shot("graphics_window")
	print("content=", s.ui._box.get_combined_minimum_size(), " shown=", s.ui._scroll.size, " options ", s.core.graphics_options()["window_size"], " res ", s.core.graphics_options()["resolution"].size())
	reach()
	await key(KEY_DOWN); state("down")
	await key(KEY_ENTER); state("Enter window size")
	await key(KEY_ESCAPE); state("Esc")
	await click("Sulge"); state("closed")
	await key(KEY_ESCAPE); state("pause")
	await click("Juhtimine"); await tick(5)
	print("speaking on controls ", s.core.speaking())
	s.close()
	quit()
