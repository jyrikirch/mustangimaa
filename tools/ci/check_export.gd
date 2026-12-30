extends SceneTree
## Checks the exported game: what is in the pack or the exe, not what is in the project folder. All other tests run from the
## project folder, where every file is there anyway; so nobody noticed that the exe had no texts (iteration 11).
## The project folder is only the list of what must be there. Start it with tools/ci/check-export.sh, which gives Godot the
## pack or the exe as its main pack in an empty folder.
## The pack does not hold this script; it is loaded by its path on the disk.

const TEXTS := "res://src/core/texts.gd"
const MAIN := "res://src/game/main.tscn"
const LETTERS := ["lower", "upper", "cursive"]
const AGES := ["3-4", "5-6", "7-9", "10-12", "13+"]
const STEP := 0.05
const SCREENS := 80            # it looks at 89 now; far fewer mean that the way through the game was cut short

var _project := ""
var _faults := []
var _errors := Errors.new()
var _keys := []
var _main: Node
var _core
var _looked := 0
var _letters := "lower"
var _started := false


## Every error of the engine or of a script while the game loads and runs is a fault.
class Errors extends Logger:
	var _mutex := Mutex.new()
	var _found := []

	func take() -> Array:
		_mutex.lock()
		var out := _found
		_found = []
		_mutex.unlock()
		return out

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int,
			_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		_mutex.lock()
		_found.append("%s %s (%s:%d)" % [code, rationale, file, line])
		_mutex.unlock()


func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		_run()
	return false


func _run() -> void:
	OS.add_logger(_errors)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--project="):
			_project = a.trim_prefix("--project=").replace("\\", "/").trim_suffix("/")
	if not FileAccess.file_exists(_project + "/i18n/texts.csv"):
		_fault("--project=<folder> does not name the project folder")
	elif not ResourceLoader.exists(MAIN):
		_fault("there is no game in the pack")
	elif FileAccess.file_exists("res://tools/ci/check_export.gd"):
		_fault("this looks at a project folder and not at an exported game")
	else:
		_check_texts()
		_check_files()
		_check_paths_in_scripts()
		await _check_running_game()
		if _looked < SCREENS:
			_fault("only %d screens were looked at, at least %d expected" % [_looked, SCREENS])
	_take_errors("at the end")
	OS.remove_logger(_errors)
	for f in _faults.slice(0, 60):
		printerr("FAIL ", f)
	print("==== Exported game: %d texts, %d screens looked at, %d faults ====" % [_keys.size(), _looked, _faults.size()])
	quit(0 if _faults.is_empty() else 1)


func _fault(what: String) -> void:
	_faults.append(what)


func _take_errors(where: String) -> void:
	for e in _errors.take():
		_fault("%s: %s" % [where, e])


# ---------------------------------------------------------------- what must be in the pack

func _check_texts() -> void:
	var expected := {}
	var f := FileAccess.open(_project + "/i18n/texts.csv", FileAccess.READ)
	f.get_csv_line()
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() > 1 and row[0] != "":
			expected[row[0]] = row[1]
	_keys = expected.keys()
	var texts = load(TEXTS)
	var wrong := []
	for key in expected:
		if texts.raw(key) != expected[key]:
			wrong.append("%s is \"%s\"" % [key, texts.raw(key)])
	if not wrong.is_empty():
		_fault("%d of %d texts are not the Estonian ones, e.g. %s" % [wrong.size(), expected.size(), ", ".join(wrong.slice(0, 5))])
	if texts.all().size() != expected.size():
		_fault("the game has %d texts, i18n/texts.csv has %d" % [texts.all().size(), expected.size()])
	for key in expected:
		if not ResourceLoader.exists("res://assets/voice/%s.ogg" % key):
			_fault("no voice for " + key)
	_take_errors("texts")


## Every file in assets/ that Godot imports (voices, sounds, pictures, fonts, models, textures), and every resource and shader.
func _check_files() -> void:
	var count := {}
	for path in _files("assets") + _files("src"):
		if path.begins_with("src/tools/"):
			continue
		var kind: String = path.get_extension()
		var imported := FileAccess.file_exists("%s/%s.import" % [_project, path])
		if imported and FileAccess.get_file_as_string("%s/%s.import" % [_project, path]).contains("importer=\"keep\""):
			continue
		if not imported and not kind in ["tres", "gdshader", "tscn", "gd"]:
			continue
		var fault := _file_fault(load("res://" + path), kind)
		if fault != "":
			_fault("%s: %s" % [path, fault])
		count[kind] = int(count.get(kind, 0)) + 1
	print("loaded from the pack: ", count)
	for kind in ["ogg", "svg", "ttf", "tres", "gltf", "fbx", "webp", "jpg", "png", "gdshader"]:
		if int(count.get(kind, 0)) == 0:
			_fault("no %s file was checked" % kind)
	_take_errors("files")


func _files(folder: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(_project.path_join(folder)):
		out.append(folder + "/" + f)
	for d in DirAccess.get_directories_at(_project.path_join(folder)):
		out.append_array(_files(folder + "/" + d))
	return out


static func _file_fault(file: Resource, kind: String) -> String:
	if file == null:
		return "does not load"
	if file is AudioStream:
		return "" if file.get_length() > 0.05 else "is empty"
	if file is Texture2D:
		return "" if file.get_width() > 0 and file.get_image() != null else "is an empty picture"
	if file is Font:
		for sign_ in "aAõÕäÄöÖüÜšž5?":
			if not file.has_char(sign_.unicode_at(0)):
				return "has no letter " + sign_
		return ""
	if file is PackedScene:
		return "" if file.can_instantiate() else "cannot be used"
	return "" if file is Script or file is Shader else "is not what a .%s file should be" % kind


## Whole paths that are written in the scripts and scenes, whatever opens them. An imported file is in the pack only in its
## imported form, so its own path must load as a resource.
func _check_paths_in_scripts() -> void:
	var find := RegEx.create_from_string("\"(res://[^\"%]+\\.[a-z0-9]+)\"")
	for path in _files("src"):
		if path.begins_with("src/tools/") or not path.get_extension() in ["gd", "tscn", "tres"]:
			continue
		for m in find.search_all(FileAccess.get_file_as_string(_project.path_join(path))):
			if load(m.get_string(1)) == null:
				_fault("%s uses %s, which the exported game cannot load" % [path, m.get_string(1)])
	_take_errors("paths in scripts")


# ---------------------------------------------------------------- the game itself

func _check_running_game() -> void:
	var folder := OS.get_environment("EXPORT_CHECK_FOLDER").replace("\\", "/")
	if not DirAccess.dir_exists_absolute(folder):
		_fault("EXPORT_CHECK_FOLDER does not name a folder for the saved games")
		return
	_main = load(MAIN).instantiate()
	_main.core_config = {"exe_dir": folder, "documents_dir": folder, "seed": 1}
	root.add_child(_main)
	_core = _main.core
	if _core == null or _main.ui == null:
		_fault("the game did not start")
		return
	_main.set_process(false)
	await _look("new player")
	for i in LETTERS.size():      # four players at most, and the age groups are looked at with one of them
		_letters = LETTERS[i]
		await _play("Mari" + "abc"[i])
	_letters = "lower"
	await _gate_tasks()
	_main.free()
	_main = null
	_core = null
	await process_frame


func _step(times := 3) -> void:
	for i in times:
		_main._process(STEP)
		await process_frame


func _play(name: String) -> void:
	if _core.screen() != "profile_create":
		_core.begin_new_profile()
	_core.create_profile({"name": name, "gender": "girl", "face": "face1", "age_group": "7-9", "letter_case": _letters, "read_aloud": true})
	for id in _core.horses_needing_name():
		await _look("naming")
		if not _core.name_horse(id, _core.suggested_horse_name(id))["ok"]:
			_fault("%s: the suggested horse name \"%s\" is not allowed" % [_letters, _core.suggested_horse_name(id)])
			_core.name_horse(id, "Tuisk")
	if _main._voice.stream == null or not _main._voice.playing:
		_fault("%s: read-aloud is on and no voice is heard" % _letters)
	await _look("stable")
	for panel in ["food", "treats"]:
		_main.ui._open_panel(panel)
		await _look(panel)
	for i in 4:
		_core.feed("carrot")
	await _look("too many treats")
	_main.ui._close_panel()
	_core.begin_care("brush")
	await _look("care")
	for h in _core.horses():
		if h["id"] != _core.selected_horse():
			_core.select_horse(h["id"])
			break
	_core.lead_horse_to("paddock")
	await _until(func(): return _core.location() == "paddock")
	await _look("paddock")
	_core.lead_horse_to("arena")
	await _look("gate")
	var t: Dictionary = _core.current_task()
	_core.answer_choice(t["choices"].find(t["answer"]))
	await _until(func(): return _core.location() == "arena")
	for b in ["food", "water", "energy", "clean", "mood"]:
		_core.debug_set_bar(_core.selected_horse(), b, 100.0)
	_core.mount()
	await _look("riding")
	_core.start_course("pony")
	await _look("course")
	_core.pause()
	await _look("pause")
	_core.open_controls()
	await _look("controls")
	_core.close_controls()
	_core.pause_select("continue")
	await _until(func(): return not _core.ride_state()["on_course"], 180.0)
	await _look("result")
	_core.dismount()
	_core.travel_to("stall")
	await _until(func(): return _core.location() == "stall")
	_main.ui._open_panel("cabinet")
	await _look("cabinet")
	var g: Dictionary = _core.open_parent_gate()
	await _look("parent gate")
	g = _core.open_parent_gate()
	_core.answer_parent_gate(str(int(g["a"]) * int(g["b"])))
	await _look("settings")
	_core.open_graphics()
	await _look("graphics")
	_core.close_graphics()
	_core.set_setting("fullscreen", false)      # then the sizes of the window are on the page
	_core.open_graphics()
	await _look("graphics in a window")
	_core.close_graphics()
	_core.set_setting("fullscreen", true)
	_core.request_delete_profile(_core.profile()["id"])
	await _look("delete question")
	_core.cancel_delete()
	_core.set_setting("reminder_minutes", 15)
	_core.close_settings()
	for i in 1000:
		if _core.screen() == "reminder":
			break
		_core.advance(1.0)
	await _look("reminder")
	_core.reminder_select("continue")
	_core.pause()
	_core.pause_select("switch_player")
	await _look("start")


func _until(done: Callable, seconds := 60.0) -> void:
	for i in ceili(seconds / STEP):
		if done.call():
			return
		if _core.screen() == "ride" and _core.ride_state()["on_course"]:
			if _core.ride_state()["gait"] != "canter":      # the older ones set the gait themselves
				_core.ride_input("up")
			if float(_core.ride_state()["takeoff_in"]) <= 0.0:
				_core.ride_input("jump")
		_core.advance(STEP)
	if not done.call():
		_fault("%s: the game does not come any further on the screen \"%s\"" % [_letters, _core.screen()])


## A task of every stage of every age group.
func _gate_tasks() -> void:
	_core.select_profile(_core.start_screen()["profiles"][0]["id"])
	_core.lead_horse_to("paddock")
	await _until(func(): return _core.location() == "paddock")
	for age in AGES:
		for stage in range(1, _core.stage_count(age) + 1):
			_core._cur["age_group"] = age
			_core._cur["math"]["stage"] = stage
			_core.lead_horse_to("arena")
			await _look("gate %s, stage %d" % [age, stage])
			var t: Dictionary = _core.current_task()
			if t.is_empty():
				_fault("no task for %s, stage %d" % [age, stage])
				return
			if t.get("choices", []).is_empty():
				_core.answer_typed(str(t["answer"]))
			else:
				_core.answer_choice(t["choices"].find(t["answer"]))
			await _until(func(): return _core.location() == "arena")
			_core.lead_horse_to("paddock")
			await _until(func(): return _core.location() == "paddock")


## Every text on the screen, also the ones Godot would translate by itself: that hides a missing text file only in part.
func _look(what: String) -> void:
	await _step()
	_looked += 1
	var where := "%s, %s" % [what, _letters]
	var seen := 0
	for c in _main.ui.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree():
			continue
		if c is Label or c is Button or c is LineEdit:
			seen += int(c.text != "")
			_check_text(c.text, where)
			if c.get_theme_font("font") == ThemeDB.fallback_font:
				_fault("%s: \"%s\" is in the engine's own font" % [where, c.text])
		_check_text(c.tooltip_text, where)
		if c is TextureRect and c.texture == null:
			_fault("%s: a picture is missing" % where)
	if seen == 0:
		_fault("%s: there is no text on the screen" % where)
	for sign_ in _main.world.find_children("*", "Label3D", true, false):
		_check_text(sign_.text, where + ", sign")
	_take_errors(where)


func _check_text(text: String, where: String) -> void:
	var low := text.to_lower()
	if not low.contains("."):
		return
	for key: String in _keys:
		if low.contains(key.to_lower()):
			_fault("%s: the screen shows the key \"%s\"" % [where, text])
			return
