extends Logger
## Collects script errors: one ends a test method half-way, and without this the runner would call it passed (CODE-32).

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
	if error_type != ERROR_TYPE_SCRIPT:
		return
	_mutex.lock()
	_found.append("%s %s (%s:%d)" % [code, rationale, file, line])
	_mutex.unlock()
