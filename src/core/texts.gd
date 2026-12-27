extends RefCounted
## The one Estonian text file (NFR-010) and the letter cases (FR-003).
## The texts are written in i18n/texts.csv. Godot imports that file as a translation and puts only the imported form into the
## exe, never the CSV itself (an include_filter does not change that). So the game reads the imported form, everywhere the same;
## after a change to the CSV: godot --headless --path . --import. It must be uncompressed (compress=0 in texts.csv.import),
## because a compressed translation cannot list its keys.

const TEXTS := "res://i18n/texts.et.translation"
const PRINT_FONT := "res://assets/fonts/NunitoExtraBold.tres"      # Nunito.ttf in weight 800 (FR-036 AC-7)
const CURSIVE_FONT := "res://assets/fonts/Kirjatahed.ttf"

static var _cache: Dictionary = {}


static func all() -> Dictionary:
	if _cache.is_empty():
		_cache = _load()
	return _cache


static func has_key(key: String) -> bool:
	return all().has(key)


static func raw(key: String) -> String:
	return str(all().get(key, key))


static func fill(template: String, params: Dictionary) -> String:
	var out := template
	for k in params:
		out = out.replace("{%s}" % k, str(params[k]))
	return out


static func format_case(s: String, letter_case: String) -> String:
	if letter_case == "upper":
		return s.to_upper()
	return s


static func font_path(letter_case: String) -> String:
	return CURSIVE_FONT if letter_case == "cursive" else PRINT_FONT


## Empty only when the file is missing or damaged: an error in the log here, and main.gd then stops the game with a message.
static func _load(path := TEXTS) -> Dictionary:
	var out := {}
	var file := load(path) as Translation
	if file != null:
		for key in file.get_message_list():
			out[String(key)] = String(file.get_message(key))
	if out.is_empty():
		push_error("The game has no texts: %s is missing or empty" % path)
	return out
