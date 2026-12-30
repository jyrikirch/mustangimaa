extends RefCounted
## What the locked tests of FR-037 and FR-039 leave out: a screen that changes while a button is held down, a settings file that is too
## large or not a number, and when the game touches the window.

const H = preload("res://tests/unit/scene_helpers.gd")
const Machine = preload("res://src/core/machine_settings.gd")
const Ui = preload("res://src/game/ui.gd")


func _folder(tag: String) -> String:
	var dir := ProjectSettings.globalize_path(H.TMP).path_join("machine_%s_%d" % [tag, Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(dir)
	return dir


func _with(tag: String, content: String) -> Machine:
	var dir := _folder(tag)
	var f := FileAccess.open(dir + "/" + Machine.FILE, FileAccess.WRITE)
	f.store_string(content)
	f.close()
	var m := Machine.new(dir, Callable())
	m.load_file()
	return m


func test_a_strange_file_gives_the_usual_settings(t) -> void:
	var usual := Machine.new(_folder("usual"), Callable()).now()
	for c in [["large", "{\"graphics_quality\": \"low\", \"x\": \"%s\"}" % "a".repeat(70000)], ["infinite", "{\"volume_music\": 1e999, \"resolution\": 1e999, \"smoothing\": -1e999}"],
			["deep", "[".repeat(3000)], ["volumes", "{\"volume_music\": true, \"volume_sfx\": -1, \"volume_voice\": \"50\"}"]]:
		t.check(_with(c[0], c[1]).now() == usual, "%s: the usual settings hold" % c[0])


func test_the_window_is_touched_only_after_a_choice(t) -> void:
	var m := Machine.new(_folder("window"), Callable())
	for c in [["resolution", 50, false], ["graphics_quality", "low", false], ["volume_music", 10, false], ["fullscreen", false, true], ["window_size", "1280x720", true],
			["window_size", "1280x720", true], ["window_size", "7x7", false], ["fullscreen", true, true]]:
		var before: int = m.window_turn
		m.choose(c[0], c[1])
		t.check((m.window_turn != before) == c[2], "%s = %s %s the window" % [c[0], c[1], "changes" if c[2] else "leaves alone"])


func _mouse(t, at: Vector2, pressed) -> void:
	var e: InputEventMouse = InputEventMouseMotion.new() if pressed == null else InputEventMouseButton.new()
	e.position = at
	e.global_position = at
	if pressed != null:
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
	t.root.push_input(e)


## The trip ends while the button is down: the menu of the new place comes only after the click, and the click still counts.
func test_no_screen_is_built_anew_under_a_held_button(t) -> void:
	t.root.size = Vector2i(1920, 1080)
	var c = H.core_with_profile("held", "7-9")
	var ui: CanvasLayer = Ui.new()
	t.root.add_child(ui)
	ui.setup(c)
	c.travel_to("paddock")
	for i in 4:
		ui.refresh(0.016)
		await ui.get_tree().process_frame
	var stop: Button = ui.menu_panel().find_children("*", "BaseButton", true, false).filter(func(b): return str(b.get_meta("fid", "")).begins_with("pause.title"))[0]
	var at := stop.get_global_rect().get_center()
	_mouse(t, at, null)
	_mouse(t, at, true)
	H.wait_until(c, func(): return c.location() == "paddock")
	for i in 3:
		ui.refresh(0.05)
		await ui.get_tree().process_frame
	t.check(is_instance_valid(stop) and stop.is_visible_in_tree() and not stop.is_queued_for_deletion(), "the held button is still there though the trip has ended")
	_mouse(t, at, false)
	t.check(c.screen() == "pause", "and letting it go pauses the game (%s)" % c.screen())
	ui.refresh(0.016)
	t.check(not is_instance_valid(stop) or not ui.menu_panel().is_ancestor_of(stop), "then the new screen is built")
	ui.get_parent().remove_child(ui)
	ui.free()
