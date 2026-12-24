extends RefCounted
## FR-019 AC-2: control names are read on focus or hover only when read-aloud is on, and without a toast.

const Core = preload("res://src/core/core.gd")
const TMP := "res://.unit-tmp"


func _core(tag: String):
	var dir := ProjectSettings.globalize_path(TMP).path_join(tag + "_" + str(Time.get_ticks_usec()))
	DirAccess.make_dir_recursive_absolute(dir)
	var c = Core.new({"exe_dir": dir, "documents_dir": dir.path_join("docs"), "clock": func(): return 1767225600.0})
	c.start()
	return c


func _with_profile(read: bool):
	var c = _core("p")
	c.begin_new_profile()
	var r: Dictionary = c.create_profile({"name": "Mia", "gender": "girl", "face": "face1", "age_group": "7-9",
		"letter_case": "lower", "read_aloud": read})
	return c if r["ok"] else null


func test_names_read_before_a_profile_unless_the_form_says_off(t) -> void:
	var c = _core("n")
	t.check(c.names_read_aloud(), "no profile, nothing chosen: names are read")
	t.check(c.names_read_aloud(true), "the form chose read-aloud on")
	t.check(not c.names_read_aloud(false), "the form chose read-aloud off")


func test_profile_setting_decides(t) -> void:
	var on = _with_profile(true)
	var off = _with_profile(false)
	t.check(on != null and off != null, "profiles were created")
	if on == null or off == null:
		return
	t.check(on.names_read_aloud(false), "a profile with read-aloud on reads names (the form choice is ignored)")
	t.check(not off.names_read_aloud(true), "a profile with read-aloud off reads nothing")


func test_speak_name_speaks_without_a_toast(t) -> void:
	var c = _core("s")
	c.drain_events()
	c.speak_name("care.brush")
	t.check(c.speaking() == ["care.brush"], "the name is spoken")
	t.check(c.drain_events().filter(func(e): return e.get("type", "") == "say").is_empty(), "no toast event")
	c.speak_name("no.such.key")
	t.check(c.speaking() == ["care.brush"], "an unknown key is ignored")
