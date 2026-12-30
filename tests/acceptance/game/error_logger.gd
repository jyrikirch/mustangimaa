extends Logger
## Counts engine and script errors raised while a test runs (Godot 4.5+ Logger API).
## Loaded only when the Logger class exists; the runner works without it.

var _mutex := Mutex.new()
var _count := 0
var _last := ""


func reset() -> void:
	_mutex.lock()
	_count = 0
	_last = ""
	_mutex.unlock()


func count() -> int:
	_mutex.lock()
	var c := _count
	_mutex.unlock()
	return c


func last() -> String:
	_mutex.lock()
	var l := _last
	_mutex.unlock()
	return l


func _log_error(function: String, file: String, line: int, code: String, rationale: String, editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
	# Only GDScript runtime errors (null access, nonexistent method, ...) fail a test. Engine errors such as a
	# failed file open are expected in some tests (unwritable folders, corrupt files) and are not counted.
	if error_type != ERROR_TYPE_SCRIPT:
		return
	_mutex.lock()
	_count += 1
	_last = "%s %s (%s:%d)" % [code, rationale, file, line]
	_mutex.unlock()


func _log_message(message: String, error: bool) -> void:
	pass
