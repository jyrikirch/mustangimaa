extends SceneTree
## A game of its own for the tests of FR-021 AC-2 and AC-3 (suites/test_fr021_closing.gd), because closing it ends the process.
## godot --headless --path . -s res://tests/acceptance/game/closing.gd -- --way=<window|menu|save> --dir=<scratch folder>
## window: the window is closed (cross, Alt+F4). menu: "Välju" is clicked. Both should end the process with exit code 0.
## save: saves all the time until the process is killed; <dir>/saving appears when it has begun.

const BARS := {"food": 33.0, "water": 44.0, "energy": 55.0, "clean": 66.0, "mood": 77.0}

var _started := false


func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		_run()
	return false


func _option(key: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.substr(key.length() + 3)
	return ""


func _player(core) -> void:
	core.create_profile({"name": "Mari", "gender": "girl", "face": "face1", "age_group": "7-9", "letter_case": "lower", "read_aloud": false})
	for id in core.horses_needing_name():
		core.name_horse(id, core.suggested_horse_name(id))


func _run() -> void:
	var dir := _option("dir")
	var env := {"exe_dir": dir + "/Mustangimaa", "documents_dir": dir + "/Documents", "seed": 1}
	if _option("way") == "save":
		_save_for_ever(env, dir)
		return
	var main: Node = load("res://src/game/main.tscn").instantiate()
	root.size = Vector2i(1920, 1080)
	main.core_config = env
	root.add_child(main)
	for i in 5:
		await process_frame
	_player(main.core)
	for i in 5:
		await process_frame
	for b in BARS:
		main.core.debug_set_bar(main.core.selected_horse(), b, BARS[b])
	if _option("way") == "window":
		root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		return
	main.core.pause()
	for i in 5:
		await process_frame
	for b in main.ui.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.text == main.core.text("pause.quit"):
			for down in [true, false]:
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.position = b.get_global_rect().get_center()
				e.global_position = e.position
				e.pressed = down
				root.push_input(e)
				if down:
					await create_timer(0.13).timeout      # held as long as a person does (FR-037)


## Saves again and again, with a different whole number in all bars each time.
func _save_for_ever(env: Dictionary, dir: String) -> void:
	var core = load("res://src/core/core.gd").new(env)
	core.start()
	_player(core)
	for i in 1000000:
		for b in BARS:
			core.debug_set_bar(core.selected_horse(), b, 30.0 + i % 60)
		core.set_coat(core.selected_horse(), ["bay", "dun"][i % 2])      # something worth saving
		core.pause()      # the bars stand still
		for k in 3:
			core.advance(0.5)
		core.pause_select("continue")
		if i == 3:
			FileAccess.open(dir + "/saving", FileAccess.WRITE).close()
