extends RefCounted
## The settings of this computer (seaded.json, FR-026 AC-3, FR-039): volumes, the picture and the window. They belong to no player.
## The file comes from outside and may be damaged or from another computer: every value is checked by itself, and what does not suit
## this screen is kept but not used.

const Catalog = preload("res://src/core/catalog.gd")
const FILE := "seaded.json"
const MAX_BYTES := 65536
const VOLUMES := {"volume_music": 70, "volume_sfx": 80, "volume_voice": 100}
const PARTS := ["resolution", "shadows", "smoothing", "grass"]
const USUAL := "medium"
const WIDEST := 3840           # pixels; a 3D picture larger than the screen is not made wider than this
const HEADLESS := {"screen": Vector2i(1920, 1080), "usable": Rect2i(0, 0, 1920, 1080),
	"frame": {"left": 0, "top": 0, "right": 0, "bottom": 0}, "window": Vector2i(1920, 1080)}

var volumes := VOLUMES.duplicate()
var window_turn := 0           # goes up each time a window or full screen was chosen, so the game knows when to touch the window
var _quality := USUAL
var _own := {}                 # the last own choices, {} when there are none yet
var _fullscreen := true
var _window := ""              # the size chosen last, "" when none was
var _path := ""
var _display: Callable


## display: answers what the screen is like now, see tests/acceptance/README.md. An empty one asks the system.
func _init(folder: String, display: Callable) -> void:
	_path = folder + "/" + FILE
	_display = display if display.is_valid() else system_display


# ---------------------------------------------------------------- the file

func load_file() -> void:
	if not FileAccess.file_exists(_path):
		return
	var f := FileAccess.open(_path, FileAccess.READ)
	if f == null or f.get_length() > MAX_BYTES:
		return
	var json := JSON.new()
	var ok := json.parse(f.get_as_text()) == OK
	f.close()
	if not ok or not json.data is Dictionary:
		return
	var d: Dictionary = json.data
	for k in VOLUMES:
		if _is_volume(d.get(k)):
			volumes[k] = int(d[k])
	if d.get("graphics_quality") is String and Catalog.GRAPHICS.has(d["graphics_quality"]):
		_quality = d["graphics_quality"]
	if d.get("fullscreen") is bool:
		_fullscreen = d["fullscreen"]
	if d.get("window_size") is String and Catalog.WINDOW_SIZES.has(d["window_size"]):
		_window = d["window_size"]
	if PARTS.any(func(p): return _known(p, d.get(p)) != null):
		for p in PARTS:
			var v = _known(p, d.get(p))
			_own[p] = v if v != null else Catalog.LEVEL_PARTS[USUAL][p]


## Returns whether the file was written.
func save_file() -> bool:
	var f := FileAccess.open(_path, FileAccess.WRITE)
	if f == null:
		return false
	var d := volumes.duplicate()
	d.merge(_own)
	d["graphics_quality"] = _quality
	d["fullscreen"] = _fullscreen
	if _window != "":
		d["window_size"] = _window
	f.store_string(JSON.stringify(d, "\t"))
	f.close()
	return true


static func _is_number(v) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT


static func _is_volume(v) -> bool:
	return _is_number(v) and v >= 0.0 and v <= 100.0


## A value of a part as the game keeps it, or null when it is not one of the choices. JSON knows no whole numbers, so 75.0 is 75.
static func _known(part: String, v):
	var all: Array = Catalog.PART_CHOICES[part]
	if all[0] is String:
		return v if v is String and all.has(v) else null
	return int(v) if _is_number(v) and v == roundf(v) and all.has(int(v)) else null


# ---------------------------------------------------------------- what holds now

func now() -> Dictionary:
	var out := volumes.duplicate()
	out.merge(parts())
	out["graphics_quality"] = _quality
	out["fullscreen"] = _fullscreen
	out["window_size"] = _window_size(_ask())
	return out


## The four parts of the picture as they hold on this screen.
func parts() -> Dictionary:
	if _quality != "custom":
		return Catalog.LEVEL_PARTS[_quality].duplicate()
	var out: Dictionary = (_own if not _own.is_empty() else Catalog.LEVEL_PARTS[USUAL]).duplicate()
	out["resolution"] = mini(out["resolution"], _resolutions(_ask()).back()["value"])
	return out


## Takes only what is offered now.
func choose(key: String, value) -> bool:
	if VOLUMES.has(key):
		if not _is_volume(value):
			return false
		volumes[key] = int(roundf(value))
	elif key == "fullscreen":
		if not value is bool:
			return false
		_fullscreen = value
		window_turn += 1
	elif key == "graphics_quality":
		if not value is String or not Catalog.GRAPHICS.has(value):
			return false
		if value == "custom" and _own.is_empty():
			_own = parts()
		_quality = value
	elif key == "window_size":
		if _fullscreen or not value is String or not _window_sizes(_ask()).has(value):
			return false
		_window = value
		window_turn += 1
	elif PARTS.has(key):
		var v = _known(key, value)
		if v == null or key == "resolution" and not _resolutions(_ask()).any(func(o): return o["value"] == v):
			return false
		_own = parts()      # the others stay as they are now, whatever was chosen earlier
		_own[key] = v
		_quality = "custom"
	else:
		return false
	return true


func options() -> Dictionary:
	var d := _ask()
	return {"resolution": _resolutions(d), "shadows": Catalog.PART_CHOICES["shadows"].duplicate(), "smoothing": Catalog.PART_CHOICES["smoothing"].duplicate(),
		"grass": Catalog.PART_CHOICES["grass"].duplicate(), "window_size": _window_sizes(d)}


func _resolutions(d: Dictionary) -> Array:
	var whole: Vector2i = d["screen"] if _fullscreen else d["window"]
	return Catalog.PART_CHOICES["resolution"].filter(func(r): return r <= 100 or whole.x * r <= WIDEST * 100).map(func(r):
		return {"value": r, "size": Vector2i((Vector2(whole) * r / 100.0).round())})


# ---------------------------------------------------------------- the window

## The room for the contents of a window inside the work area.
static func _room(d: Dictionary) -> Rect2i:
	var frame: Dictionary = d["frame"]
	return (d["usable"] as Rect2i).grow_individual(-frame["left"], -frame["top"], -frame["right"], -frame["bottom"])


static func _pixels(window_size: String) -> Vector2i:
	return Vector2i(int(window_size.get_slice("x", 0)), int(window_size.get_slice("x", 1)))


## The sizes that fit; the smallest one always.
static func _window_sizes(d: Dictionary) -> Array:
	var room := _room(d).size
	return Catalog.WINDOW_SIZES.filter(func(w): return w == Catalog.WINDOW_SIZES[0] or _pixels(w).x <= room.x and _pixels(w).y <= room.y)


## The size chosen, or the largest that fits.
func _window_size(d: Dictionary) -> String:
	var fit := _window_sizes(d)
	return _window if fit.has(_window) else fit.back()


## Where the contents of the window belong on the screen: in the middle of the work area. Empty with full screen on.
func window_rect() -> Rect2i:
	if _fullscreen:
		return Rect2i()
	var d := _ask()
	var room := _room(d)
	var size := _pixels(_window_size(d))
	var part := minf(1.0, minf(float(room.size.x) / size.x, float(room.size.y) / size.y))      # a screen smaller than the smallest size
	size = Vector2i((Vector2(size) * part).floor())
	return Rect2i(room.position + (room.size - size) / 2, size)


func _ask() -> Dictionary:
	return _display.call()


## The screen the game is on, as the system tells it. A window that fills the screen has no frame, so there the usual one of Windows
## for this scaling is taken; the game measures again when the window is there.
static func system_display() -> Dictionary:
	if DisplayServer.get_name() == "headless":
		return HEADLESS
	var here := DisplayServer.window_get_current_screen()
	var frame := {}
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED:
		var inner := DisplayServer.window_get_position()
		var outer := DisplayServer.window_get_position_with_decorations()
		var more := DisplayServer.window_get_size_with_decorations() - DisplayServer.window_get_size()
		frame = {"left": inner.x - outer.x, "top": inner.y - outer.y, "right": more.x - inner.x + outer.x, "bottom": more.y - inner.y + outer.y}
	else:
		var scale := DisplayServer.screen_get_dpi(here) / 96.0
		frame = {"left": ceili(8 * scale), "top": ceili(31 * scale), "right": ceili(8 * scale), "bottom": ceili(8 * scale)}
	return {"screen": DisplayServer.screen_get_size(here), "usable": DisplayServer.screen_get_usable_rect(here), "frame": frame,
		"window": DisplayServer.window_get_size()}
