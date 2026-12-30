extends RefCounted
## FR-019 AC-5 with real voice files: the voice channel holds a line for as long as its recording lasts, so a
## synthesised line is never cut off by the text-length estimate. Silent placeholders keep the estimate.

const Core = preload("res://src/core/core.gd")
const TMP := "res://.unit-tmp"


func _core(tag: String, lengths: Dictionary):
	var dir := ProjectSettings.globalize_path(TMP).path_join(tag + "_" + str(Time.get_ticks_usec()))
	DirAccess.make_dir_recursive_absolute(dir)
	var c = Core.new({"exe_dir": dir, "documents_dir": dir.path_join("docs"), "clock": func(): return 1767225600.0,
		"voice_length": func(key: String) -> float: return float(lengths.get(key, 0.0))})
	c.start()
	return c


func test_a_long_recording_is_not_cut_off(t) -> void:
	var c = _core("long", {"common.yes": 5.0})
	c.speak("common.yes")
	c.advance(4.5)
	t.check(c.speaking() == ["common.yes"], "still speaking after 4.5 s of a 5 s recording")
	c.advance(1.0)
	t.check(c.speaking().is_empty(), "finished after the recording")


func test_a_short_or_unknown_length_keeps_the_estimate(t) -> void:
	var c = _core("short", {"common.yes": 0.01})
	c.speak("common.yes")
	c.advance(0.5)
	t.check(c.speaking() == ["common.yes"], "the text-length estimate is the minimum")
	c.advance(5.0)
	t.check(c.speaking().is_empty(), "finished")
