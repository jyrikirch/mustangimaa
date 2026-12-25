extends RefCounted
## The one Estonian text file (NFR-010) and the letter cases (FR-003).
## The game reads i18n/texts.csv directly so the logic works headless and in the exported game
## (the export preset includes the CSV); Godot's TranslationServer gets the same file for later languages.

const TEXTS_CSV := "res://i18n/texts.csv"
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


static func _load() -> Dictionary:
	var out := {}
	var f := FileAccess.open(TEXTS_CSV, FileAccess.READ)
	if f == null:
		return out
	var header := f.get_csv_line()
	var col := header.find("et")
	while col >= 0 and not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() > col and row[0] != "":
			out[row[0]] = row[col]
	f.close()
	return out
