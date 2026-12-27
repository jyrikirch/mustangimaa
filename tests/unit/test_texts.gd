extends RefCounted
## The texts come from the imported form of i18n/texts.csv, the only one that is in the exe (iteration 11). What the exported game
## really holds is checked by tools/ci/check-export.sh.

const Texts = preload("res://src/core/texts.gd")
const CSV := "res://i18n/texts.csv"


func test_the_imported_texts_are_those_of_the_csv(t) -> void:
	var f := FileAccess.open(CSV, FileAccess.READ)
	t.check(f.get_csv_line() == PackedStringArray(["keys", "et"]), "the first row names the columns")
	var rows := 0
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() < 2:
			continue
		rows += 1
		t.check(Texts.raw(row[0]) == row[1], "%s is \"%s\" and not \"%s\" (import the project again)" % [row[0], Texts.raw(row[0]), row[1]])
	t.check(rows > 1000 and Texts.all().size() == rows, "%d texts for %d rows" % [Texts.all().size(), rows])


func test_a_missing_text_file_is_an_error(t) -> void:
	var errors := Errors.new()
	OS.add_logger(errors)
	var texts: Dictionary = Texts._load("res://i18n/no-such-file.translation")
	OS.remove_logger(errors)
	t.check(texts.is_empty(), "there are no texts")
	t.check(errors.found.any(func(e): return e.contains("The game has no texts")), "and the log says so (%s)" % [errors.found])


## An include_filter cannot bring a file into the exe that Godot imports, so it must not look as if it did.
func test_the_export_does_not_count_on_an_imported_file(t) -> void:
	var cfg := ConfigFile.new()
	t.check(cfg.load("res://export_presets.cfg") == OK, "export_presets.cfg loads")
	for path in str(cfg.get_value("preset.0", "include_filter", "")).split(",", false):
		t.check(not FileAccess.file_exists("res://%s.import" % path.strip_edges()), "%s is imported" % path)


class Errors extends Logger:
	var found := []

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String, _editor_notify: bool, _error_type: int,
			_backtraces: Array[ScriptBacktrace]) -> void:
		found.append(code + rationale)
