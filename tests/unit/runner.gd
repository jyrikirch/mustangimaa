extends SceneTree
## Unit-test runner for the game's domain modules (src/core). Every test_*.gd file in this folder is a RefCounted
## with test_* methods; a method fails by calling check() with false. Exit code 1 when any check fails.
## Usage: godot --headless --path . -s res://tests/unit/runner.gd

const DIR := "res://tests/unit"

var failures: Array = []
var _current := ""


func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append("%s: %s" % [_current, what])


func _initialize() -> void:
	var count := 0
	for f in DirAccess.get_files_at(DIR):
		if not (f.begins_with("test_") and f.ends_with(".gd")):
			continue
		var script := load(DIR.path_join(f)) as GDScript
		if script == null or not script.can_instantiate():
			failures.append("%s: does not parse" % f)
			continue
		var suite: Object = script.new()
		for m in suite.get_method_list():
			if not String(m["name"]).begins_with("test_"):
				continue
			_current = "%s.%s" % [f.get_basename(), m["name"]]
			count += 1
			print("RUN  ", _current)
			suite.call(m["name"], self)
	for line in failures:
		printerr("FAIL ", line)
	print("==== Unit tests: %d tests, %d failed checks ====" % [count, failures.size()])
	quit(1 if failures.size() > 0 else 0)
