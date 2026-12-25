extends SceneTree
## Headless acceptance-test runner (no addons, NFR-002).
## godot --headless --path . -s res://tests/acceptance/game/runner.gd [-- --filter=<text>]
## Runs every res://tests/acceptance/game/suites/test_*.gd. Exit code 0 only when every test passed.

const SUITES_DIR := "res://tests/acceptance/game/suites"
const CORE_PATH := "res://src/core/core.gd"
const TMP_ROOT := "res://.acceptance-tmp"
const DONE_TOKEN := "__ACCEPTANCE_TEST_DONE__"  # same value as suite.gd DONE

const SCENE_SUITE := "res://tests/acceptance/game/scene_suite.gd"

var _logger = null
var _started := false


## The tests run from the first frame on: only then is the root window inside the tree, which the 3D suites need.
func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		OS.low_processor_usage_mode_sleep_usec = 1   # headless frames follow each other without a pause
		_run()
	return false


## A test method may be a coroutine (the 3D suites step real frames); await returns at once for the others.
func _run() -> void:
	var filter := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--filter="):
			filter = arg.substr(9)
	_install_error_logger()
	var tmp_abs := _own_folder()

	var core_present := FileAccess.file_exists(CORE_PATH) or ResourceLoader.exists(CORE_PATH)
	var total := 0
	var passed := 0
	var failed := 0
	var failures: Array = []
	var files: Array = []
	var dir := DirAccess.open(SUITES_DIR)
	if dir == null:
		printerr("Cannot open ", SUITES_DIR)
		quit(2)
		return
	for f in dir.get_files():
		if f.begins_with("test_") and f.ends_with(".gd"):
			files.append(f)
	files.sort()

	var scene_suite = load(SCENE_SUITE)
	if scene_suite != null and (filter == "" or filter.contains("NFR-0")):
		scene_suite.start_tools(tmp_abs)

	for f in files:
		var path: String = SUITES_DIR + "/" + f
		var suite_script = load(path)
		if suite_script == null or not (suite_script is GDScript) or not suite_script.can_instantiate():
			total += 1
			failed += 1
			failures.append("SUITE LOAD ERROR " + path)
			print("FAIL  [suite did not load] ", path)
			continue
		var suite = suite_script.new()
		suite.setup_suite(tmp_abs + "/" + f.get_basename(), CORE_PATH)
		suite.define()
		for t in suite.registered_tests():
			var name: String = t["name"]
			if filter != "" and name.find(filter) == -1:
				continue
			total += 1
			if t["needs_core"] and not core_present:
				failed += 1
				var msg := "NOT IMPLEMENTED: %s does not exist" % CORE_PATH
				failures.append(name + " -- " + msg)
				print("FAIL  ", name, " -- ", msg)
				continue
			suite.begin_test(name)
			_reset_error_count()
			var started := Time.get_ticks_msec()
			var ret = await suite.call(t["method"])
			var errs := _error_count()
			var problems: Array = suite.end_test()
			if typeof(ret) != TYPE_STRING or ret != DONE_TOKEN:
				problems.append("test aborted before its end (script error or missing facade method)")
			if errs > 0:
				problems.append("%d engine/script error(s) during the test: %s" % [errs, _last_error()])
			var ms := Time.get_ticks_msec() - started
			if problems.is_empty():
				passed += 1
				print("PASS  ", name, "  (", ms, " ms)")
			else:
				failed += 1
				var joined := "; ".join(PackedStringArray(problems.map(func(p): return str(p))))
				failures.append(name + " -- " + joined)
				print("FAIL  ", name, " -- ", joined, "  (", ms, " ms)")
		suite.teardown_suite()

	if scene_suite != null:
		scene_suite.close_game()
	print("")
	print("==== Acceptance summary: %d tests, %d passed, %d failed ====" % [total, passed, failed])
	_remove_tree(tmp_abs)
	quit(0 if failed == 0 and total > 0 else 1)


## Every run has its own scratch folder, run-<start time>-<process>. Two runs in the same project folder used to delete each
## other's saves, which made a few tests fail now and then. What runs of over 2 hours ago left behind is removed.
func _own_folder() -> String:
	var root := ProjectSettings.globalize_path(TMP_ROOT)
	DirAccess.make_dir_recursive_absolute(root)
	if not FileAccess.file_exists(root + "/.gdignore"):
		var gd := FileAccess.open(root + "/.gdignore", FileAccess.WRITE)
		if gd != null:
			gd.close()
	var now := int(Time.get_unix_time_from_system())
	for old in DirAccess.get_directories_at(root):
		if not old.begins_with("run-") or now - int(old.get_slice("-", 1)) > 7200:
			_remove_tree(root + "/" + old)
	var own := "%s/run-%d-%d" % [root, now, OS.get_process_id()]
	DirAccess.make_dir_recursive_absolute(own)
	return own


func _install_error_logger() -> void:
	if not ClassDB.class_exists("Logger"):
		return
	var logger_script = load("res://tests/acceptance/game/error_logger.gd")
	if logger_script == null or not (logger_script is GDScript) or not logger_script.can_instantiate():
		return
	_logger = logger_script.new()
	if _logger != null:
		OS.add_logger(_logger)


func _reset_error_count() -> void:
	if _logger != null:
		_logger.reset()


func _error_count() -> int:
	return _logger.count() if _logger != null else 0


func _last_error() -> String:
	return _logger.last() if _logger != null else ""


func _remove_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.include_hidden = true
	for sub in d.get_directories():
		_remove_tree(path + "/" + sub)
	for file in d.get_files():
		DirAccess.remove_absolute(path + "/" + file)
	DirAccess.remove_absolute(path)
