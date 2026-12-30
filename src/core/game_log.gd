extends RefCounted
## SEC-004 / NFR-014: the game's own log. Two files next to the exe (current and previous), each at most
## 1 MB; the oldest is removed. Profile and horse names are masked before a line is written.

const MAX_BYTES := 1048576
const CURRENT := "mustangimaa.log"
const PREVIOUS := "mustangimaa.1.log"
const MASK := "***"

var _dir := ""
var _file: FileAccess = null
var _size := 0


func _init(folder: String) -> void:
	_dir = folder


func write(message: String, secrets: Array) -> void:
	var line := "%s %s\n" % [Time.get_datetime_string_from_system(true), _mask(message, secrets)]
	var bytes := line.to_utf8_buffer()
	if bytes.size() > MAX_BYTES / 2:
		bytes = bytes.slice(0, MAX_BYTES / 2)
	if _file == null and not _open():
		return
	if _size + bytes.size() > MAX_BYTES:
		_rotate()
		if _file == null:
			return
	_file.store_buffer(bytes)
	_size += bytes.size()


func close() -> void:
	if _file != null:
		_file.close()
		_file = null


func _open() -> bool:
	var path := _dir + "/" + CURRENT
	if FileAccess.file_exists(path):
		_file = FileAccess.open(path, FileAccess.READ_WRITE)
		if _file != null:
			_file.seek_end()
	else:
		_file = FileAccess.open(path, FileAccess.WRITE)
	_size = _file.get_length() if _file != null else 0
	return _file != null


func _rotate() -> void:
	close()
	var cur := _dir + "/" + CURRENT
	var prev := _dir + "/" + PREVIOUS
	if FileAccess.file_exists(prev):
		DirAccess.remove_absolute(prev)
	DirAccess.rename_absolute(cur, prev)
	_file = FileAccess.open(cur, FileAccess.WRITE)
	_size = 0


static func _mask(message: String, secrets: Array) -> String:
	var out := message
	var names := secrets.filter(func(s): return typeof(s) == TYPE_STRING and s.length() > 0)
	names.sort_custom(func(a, b): return a.length() > b.length())
	for s in names:
		out = out.replacen(s, MASK)
	return out.replace("\n", " ").replace("\r", " ")
