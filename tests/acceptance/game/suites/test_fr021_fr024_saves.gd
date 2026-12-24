extends "res://tests/acceptance/game/suite.gd"
## FR-021 autosave, FR-022 save folder, FR-023 moving the game, FR-024 corrupt files, SEC-003 untrusted saves,
## SEC-006 retention, NFR-006 portable folder.

const UNREADABLE_TEXT := "Seda mängijat ei saanud avada"


func define() -> void:
	test("FR-021 / AC-1: care, a solved task, a finished ride, a horse name and a settings change are on disk within 2 s", "t_fr021_ac1")
	test("FR-021 / AC-2: closing the window saves the profile first", "t_fr021_ac2")
	test("FR-021 / AC-3: an interrupted save leaves a whole old or new profile; the old one is kept as backup", "t_fr021_ac3")
	test("FR-021 / AC-4: everything saved is the same after loading", "t_fr021_ac4")
	test("FR-022 / AC-1: each profile is its own file in the save folder next to the exe", "t_fr022_ac1")
	test("FR-022 / AC-2: when the exe folder is read-only saves go to Documents/Mustangimaa/save without errors", "t_fr022_ac2")
	test("FR-022 / AC-3: parent settings show the full save folder path", "t_fr022_ac3")
	test("FR-023 / AC-1: a copied game folder shows all profiles with the same progress", "t_fr023_ac1")
	test("FR-023 / AC-2: a profile file from another PC appears next to the existing ones", "t_fr023_ac2")
	test("FR-023 / AC-3: with more than 4 files the 4 last played show and no file is changed", "t_fr023_ac3")
	test("FR-024 / AC-1: a corrupt profile file does not crash the game and the backup is used", "t_fr024_ac1")
	test("FR-024 / AC-2: with the backup also broken the profile shows a message, the file becomes .rikutud and others work", "t_fr024_ac2")
	test("SEC-003: unknown fields are ignored; out-of-range values, oversize, non-UTF-8 and non-object files are rejected", "t_sec003_values")
	test("SEC-003: Godot resources, scenes, scripts and packs in the save folder are never loaded", "t_sec003_resources")
	test("SEC-006: deleting removes the backup too; .rikutud files are kept until a parent removes them", "t_sec006")
	test("NFR-006: with a writable game folder nothing is written outside it", "t_nfr006")


func _bak(main: String) -> String:
	return main + ".bak"


# ------------------------------------------------------------------ FR-021

func t_fr021_ac1():
	var core = boot(new_env())
	var id := new_game(core, "Mari", "5-6")
	lead(core, "stall")
	run(core, 3.0)
	# care
	core.debug_set_bar(core.selected_horse(), "clean", 20.0)
	finish_care(core, "brush")
	var clean_now := float(core.bars()["clean"])
	run(core, 2.0, 0.5)
	var s1 = snapshot_boot(core, id)
	expect_near(s1.bars().get("clean"), clean_now, 2.0, "cleanliness after care, from disk")
	# horse name
	var h := horse_of_type(core, "pony")
	core.name_horse(h["id"], "Välk")
	run(core, 2.0, 0.5)
	var s2 = snapshot_boot(core, id)
	expect(s2.horses().any(func(x): return x["name"] == "Välk"), "horse name on disk within 2 s")
	# solved task
	var solved_before := int(core.math_progress()["solved"])
	pass_gate(core, "arena", true)
	run(core, 2.0, 0.5)
	var s3 = snapshot_boot(core, id)
	expect_eq(int(s3.math_progress()["solved"]), solved_before + 1, "solved task on disk within 2 s")
	# finished ride
	refill(core)
	core.mount()
	core.start_course("pony")
	ride(core, ["clean", "clean", "clean", "clean"])
	run(core, 2.0, 0.5)
	var s4 = snapshot_boot(core, id)
	expect(not s4.best_result(core.selected_horse(), "pony").is_empty(), "ride result on disk within 2 s")
	# settings
	open_settings(core)
	core.set_setting("letter_case", "cursive")
	run(core, 2.0, 0.5)
	var s5 = snapshot_boot(core, id)
	expect_eq(s5.profile().get("letter_case", ""), "cursive", "settings change on disk within 2 s")
	return done()


func t_fr021_ac2():
	for how in ["request_quit", "pause_quit"]:
		var env := new_env()
		var core = boot(env)
		var id := new_game(core, "Mari", "7-9")
		lead(core, "stall")
		var values := {"food": 33.0, "water": 44.0, "energy": 55.0, "clean": 66.0, "mood": 77.0}
		for b in values:
			core.debug_set_bar(core.selected_horse(), b, values[b])
		if how == "request_quit":
			core.request_quit()
		else:
			core.pause()
			core.pause_select("quit")
		expect_eq(core.screen(), "quit", "game closes (%s)" % how)
		var c2 = boot(env)
		c2.select_profile(id)
		for b in values:
			expect_near(c2.bars().get(b), values[b], 0.01, "bar %s saved on close (%s)" % [b, how])
	return done()


func t_fr021_ac3():
	var env := new_env()
	var core = boot(env)
	var id := new_game(core, "Mari", "7-9")
	lead(core, "stall")
	core.debug_set_bar(core.selected_horse(), "clean", 20.0)
	finish_care(core, "brush")
	run(core, 3.0)
	core.request_quit()
	var save: String = env["exe_dir"] + "/save"
	var main := profile_file(save, "Mari")
	expect(main.ends_with(".json"), "profile file is .json: " + main)
	expect(FileAccess.file_exists(_bak(main)), "previous version kept as backup " + _bak(main))
	expect(JSON.parse_string(read_text(main)) is Dictionary, "main profile file is whole JSON")
	expect(JSON.parse_string(read_text(_bak(main))) is Dictionary, "backup file is whole JSON")
	# A save interrupted while writing the temporary file leaves the real file untouched.
	write_text(main + ".tmp", read_text(main).substr(0, 25))
	var c2 = boot(env)
	expect(c2.select_profile(id), "profile loads with a half-written temporary file next to it")
	expect_eq(c2.profile().get("name", ""), "Mari", "profile name")
	# A main file cut in half (power loss) falls back to the backup.
	c2.request_quit()
	var full := read_text(main)
	write_text(main, full.substr(0, full.length() / 2))
	var c3 = boot(env)
	var entry := {}
	for p in c3.start_screen()["profiles"]:
		if p["id"] == id:
			entry = p
	expect(bool(entry.get("readable", false)), "half-written profile must load from its backup")
	expect(c3.select_profile(id), "select profile restored from backup")
	return done()


func _state(core) -> Dictionary:
	var best := {}
	for h in core.horses():
		for c in ["pony", "meadow"]:
			best["%s/%s" % [h["id"], c]] = core.best_result(h["id"], c)
	return {
		"location": core.location(), "selected": core.selected_horse(), "horses": core.horses(),
		"bars": core.bars(), "math": core.math_progress(), "best": best,
		"meadow": core.course_unlocked("meadow"), "awards": core.awards(), "profile": core.profile(),
	}


func t_fr021_ac4():
	var env := new_env()
	var core = boot(env)
	var id := new_game(core, "Mari", "5-6")
	var coats: Array = core.coat_colors()
	var pony := horse_of_type(core, "pony")
	core.name_horse(pony["id"], "Täpi")
	core.set_coat(pony["id"], coats[2]["id"])
	pass_gate(core, "arena", true)
	pass_gate(core, "arena", false)
	refill(core)
	core.mount()
	core.start_course("pony")
	ride(core, ["clean", "clean", "clean", "clean"])
	core.dismount()
	lead(core, "stall")
	var before := _state(core)
	core = restart(core, env)
	core.select_profile(id)
	var after := _state(core)
	for k in ["location", "selected", "horses", "meadow", "awards", "profile", "best"]:
		expect_eq(var_to_str(after[k]), var_to_str(before[k]), "%s after loading" % k)
	for b in BARS:
		expect_near(after["bars"][b], float(before["bars"][b]), 0.01, "bar %s after loading" % b)
	for k in ["age_group", "stage", "recent", "solved"]:
		expect_eq(var_to_str(after["math"][k]), var_to_str(before["math"][k]), "math %s after loading" % k)
	expect_near(after["math"]["stage_play_time"], float(before["math"]["stage_play_time"]), 1.0, "time on stage after loading")
	return done()


# ------------------------------------------------------------------ FR-022

func _same_path(a: String, b: String) -> bool:
	return a.replace("\\", "/").simplify_path().to_lower() == b.replace("\\", "/").simplify_path().to_lower()


func t_fr022_ac1():
	var env := new_env()
	var core = boot(env)
	var save: String = env["exe_dir"] + "/save"
	expect(_same_path(core.save_dir(), save), "save folder %s, expected %s" % [core.save_dir(), save])
	new_game(core, "Mari", "7-9")
	core.pause()
	core.pause_select("switch_player")
	new_game(core, "Jaan", "7-9")
	run(core, 3.0)
	expect_eq(json_files(save).size(), 2, "one file per profile in exe/save")
	profile_file(save, "Mari")
	profile_file(save, "Jaan")
	return done()


func t_fr022_ac2():
	var env := new_unwritable_env()
	var core = boot(env)
	var fallback: String = env["documents_dir"] + "/Mustangimaa/save"
	expect(_same_path(core.save_dir(), fallback), "fallback save folder %s, expected %s" % [core.save_dir(), fallback])
	var id := new_game(core, "Mari", "7-9")
	expect_eq(core.screen(), "farm", "the game goes on")
	run(core, 3.0)
	profile_file(fallback, "Mari")
	core = restart(core, env)
	expect(core.select_profile(id), "profile found again in the fallback folder")
	return done()


func t_fr022_ac3():
	var env := new_env()
	var core = boot(env)
	new_game(core, "Mari", "7-9")
	open_settings(core)
	var shown: String = str(core.settings().get("save_dir", ""))
	expect(shown.is_absolute_path(), "save folder in settings must be a full path: " + shown)
	expect(_same_path(shown, env["exe_dir"] + "/save"), "settings show %s" % shown)
	return done()


# ------------------------------------------------------------------ FR-023

func t_fr023_ac1():
	var env := new_env()
	var core = boot(env)
	var a := new_game(core, "Mari", "5-6")
	pass_gate(core, "arena", true)
	core.pause()
	core.pause_select("switch_player")
	var b := new_game(core, "Jaan", "10-12")
	pass_gate(core, "arena", true)
	pass_gate(core, "arena", true)
	core.request_quit()
	var other := new_env("other-pc")
	copy_dir(env["exe_dir"], other["exe_dir"])
	var c2 = boot(other)
	var names := []
	for p in c2.start_screen()["profiles"]:
		names.append(p["name"])
	names.sort()
	expect_eq(names, ["Jaan", "Mari"], "profiles on the other PC")
	c2.select_profile(a)
	expect_eq(int(c2.math_progress()["solved"]), 1, "Mari's progress on the other PC")
	c2.pause()
	c2.pause_select("switch_player")
	c2.select_profile(b)
	expect_eq(int(c2.math_progress()["solved"]), 2, "Jaan's progress on the other PC")
	return done()


func t_fr023_ac2():
	var env_a := new_env("pc-a")
	var a = boot(env_a)
	new_game(a, "Mari", "7-9")
	a.request_quit()
	var env_b := new_env("pc-b")
	var b = boot(env_b)
	var jaan := new_game(b, "Jaan", "7-9")
	b.request_quit()
	var src := profile_file(env_b["exe_dir"] + "/save", "Jaan")
	DirAccess.copy_absolute(src, env_a["exe_dir"] + "/save/" + src.get_file())
	var a2 = boot(env_a)
	var names := []
	for p in a2.start_screen()["profiles"]:
		names.append(p["name"])
	names.sort()
	expect_eq(names, ["Jaan", "Mari"], "brought profile shown next to the existing one")
	expect(a2.select_profile(jaan), "brought profile opens")
	return done()


func t_fr023_ac3():
	var env_a := new_env("pc-a")
	var core = boot(env_a)
	var ids := {}
	var t0 := clock_now
	var names := ["Anna", "Berit", "Carmen", "Dora"]
	for i in names.size():
		if core.screen() != "profile_create" and core.screen() != "start":
			core.pause()
			core.pause_select("switch_player")
		clock_now = t0 + 100.0 * (i + 1)
		ids[names[i]] = new_game(core, names[i], "7-9")
		run(core, 3.0)
	core.request_quit()
	var env_b := new_env("pc-b")
	clock_now = t0 + 500.0
	var b = boot(env_b)
	new_game(b, "Eeva", "7-9")
	run(b, 3.0)
	b.request_quit()
	var src := profile_file(env_b["exe_dir"] + "/save", "Eeva")
	var save_a: String = env_a["exe_dir"] + "/save"
	DirAccess.copy_absolute(src, save_a + "/" + src.get_file())
	var before := {}
	for f in files_in(save_a):
		before[f] = FileAccess.get_file_as_bytes(save_a + "/" + f)
	clock_now = t0 + 600.0
	var c = boot(env_a)
	var shown := []
	for p in c.start_screen()["profiles"]:
		shown.append(p["name"])
	shown.sort()
	expect_eq(shown, ["Berit", "Carmen", "Dora", "Eeva"], "the 4 last played profiles")
	for f in before:
		expect(FileAccess.file_exists(save_a + "/" + f), "file %s removed" % f)
		expect(FileAccess.get_file_as_bytes(save_a + "/" + f) == before[f], "file %s changed" % f)
	return done()


# ------------------------------------------------------------------ FR-024

func _two_profiles(env: Dictionary) -> Dictionary:
	var core = boot(env)
	var mari := new_game(core, "Mari", "7-9")
	run(core, 3.0)
	core.name_horse(horse_of_type(core, "pony")["id"], "Tuisk")
	run(core, 3.0)
	core.pause()
	core.pause_select("switch_player")
	var jaan := new_game(core, "Jaan", "7-9")
	run(core, 3.0)
	core.request_quit()
	return {"mari": mari, "jaan": jaan}


func _entry(core, id: String) -> Dictionary:
	for p in core.start_screen()["profiles"]:
		if p["id"] == id:
			return p
	return {}


func t_fr024_ac1():
	var env := new_env()
	var ids := _two_profiles(env)
	var save: String = env["exe_dir"] + "/save"
	var main := profile_file(save, "Mari")
	expect(FileAccess.file_exists(_bak(main)), "backup exists")
	write_text(main, "{\"this is\": not json at all ]]]")
	var core = boot(env)
	expect(core != null, "game started")
	var e := _entry(core, ids["mari"])
	expect(bool(e.get("readable", false)), "profile must load from the backup")
	expect(core.select_profile(ids["mari"]), "profile opens from the backup")
	expect_eq(core.profile().get("name", ""), "Mari", "name from the backup")
	return done()


func t_fr024_ac2():
	var env := new_env()
	var ids := _two_profiles(env)
	var save: String = env["exe_dir"] + "/save"
	var main := profile_file(save, "Mari")
	var garbage := "garbage \u0001\u0002 not a profile"
	write_text(main, garbage)
	write_text(_bak(main), "also garbage")
	var core = boot(env)
	var e := _entry(core, ids["mari"])
	if e.is_empty():
		for p in core.start_screen()["profiles"]:
			if not bool(p.get("readable", true)):
				e = p
	expect(not e.is_empty(), "the broken profile must still be shown on the start screen")
	expect_eq(e.get("readable", true), false, "broken profile marked unreadable")
	expect_eq(texts().get(e.get("message_key", ""), ""), UNREADABLE_TEXT, "message for the broken profile")
	var rikutud := files_in(save).filter(func(f): return f.ends_with(".rikutud"))
	expect(rikutud.size() >= 1, "broken file renamed to .rikutud, files: %s" % str(files_in(save)))
	expect(not FileAccess.file_exists(main), "broken file must be renamed, not left as .json")
	var kept := false
	for f in rikutud:
		if read_text(save + "/" + f) == garbage:
			kept = true
	expect(kept, "the broken file's content must be kept, not deleted")
	expect(core.select_profile(ids["jaan"]), "the other profile still works")
	expect_eq(core.profile().get("name", ""), "Jaan", "other profile name")
	return done()


# ------------------------------------------------------------------ SEC-003

## Creates Mari, sets a distinctive mood, saves, deletes the backup. Returns {env, id, main}.
func _single(mood := 37.0) -> Dictionary:
	var env := new_env()
	var core = boot(env)
	var id := new_game(core, "Mari", "7-9")
	core.debug_set_bar(core.selected_horse(), "mood", mood)
	core.request_quit()
	var save: String = env["exe_dir"] + "/save"
	var main := profile_file(save, "Mari")
	DirAccess.remove_absolute(_bak(main))
	return {"env": env, "id": id, "main": main}


func t_sec003_values():
	# Unknown fields are ignored.
	var s := _single()
	var data = JSON.parse_string(read_text(s["main"]))
	expect(data is Dictionary, "profile file is a JSON object")
	if data is Dictionary:
		data["zz_unknown_field"] = {"nested": [1, 2, 3], "x": "y"}
		write_text(s["main"], JSON.stringify(data))
	var c1 = boot(s["env"])
	expect(bool(_entry(c1, s["id"]).get("readable", false)), "a file with an unknown field must load")
	# Out-of-range number.
	s = _single()
	var r := replace_number(JSON.parse_string(read_text(s["main"])), 37.0, 9999)
	expect(r[1] >= 1, "test setup: mood value 37 not found in the save file")
	write_text(s["main"], JSON.stringify(r[0]))
	var c2 = boot(s["env"])
	var e2 := _entry(c2, s["id"])
	if bool(e2.get("readable", false)):
		c2.select_profile(s["id"])
		expect(float(c2.bars()["mood"]) <= 100.0, "out-of-range bar value accepted: %s" % c2.bars()["mood"])
	# Out-of-range age group.
	s = _single()
	var r2 := replace_string(JSON.parse_string(read_text(s["main"])), "7-9", "99-100")
	expect(r2[1] >= 1, "test setup: age group not found in the save file")
	write_text(s["main"], JSON.stringify(r2[0]))
	var c3 = boot(s["env"])
	if bool(_entry(c3, s["id"]).get("readable", false)):
		c3.select_profile(s["id"])
		expect(AGE_GROUPS.has(c3.profile().get("age_group", "")), "invalid age group accepted")
	# Invalid name.
	s = _single()
	var r3 := replace_string(JSON.parse_string(read_text(s["main"])), "Mari", "<script>alert(1)</script>")
	write_text(s["main"], JSON.stringify(r3[0]))
	var c4 = boot(s["env"])
	for p in c4.start_screen()["profiles"]:
		expect(str(p.get("name", "")).find("<") == -1, "invalid name from a file shown: " + str(p.get("name")))
	# Oversize file (over 1 MB) is rejected even if otherwise valid.
	s = _single()
	var big = JSON.parse_string(read_text(s["main"]))
	big["zz_padding"] = "a".repeat(1100000)
	write_text(s["main"], JSON.stringify(big))
	var c5 = boot(s["env"])
	expect_eq(_entry(c5, s["id"]).get("readable", true), false, "a profile file over 1 MB must be rejected")
	# Not UTF-8.
	s = _single()
	write_bytes(s["main"], PackedByteArray([0x7B, 0x22, 0xFF, 0xFE, 0xC3, 0x28, 0x22, 0x3A, 0x31, 0x7D]))
	var c6 = boot(s["env"])
	expect(c6 != null, "game starts with a non-UTF-8 file")
	expect_eq(_entry(c6, s["id"]).get("readable", true), false, "non-UTF-8 profile rejected")
	# Not an object.
	s = _single()
	write_text(s["main"], "[1, 2, 3]")
	var c7 = boot(s["env"])
	expect_eq(_entry(c7, s["id"]).get("readable", true), false, "a JSON array is not a profile")
	return done()


func t_sec003_resources():
	var env := new_env()
	var core = boot(env)
	var id := new_game(core, "Mari", "7-9")
	core.request_quit()
	var save: String = env["exe_dir"] + "/save"
	var marker: String = env["exe_dir"].get_base_dir() + "/PWNED.txt"
	var payload := "extends Resource\nfunc _init():\n\tvar f = FileAccess.open(\"%s\", FileAccess.WRITE)\n\tif f: f.store_string(\"pwned\")\n" % marker
	write_text(save + "/evil.gd", payload)
	var tres := "[gd_resource type=\"Resource\" load_steps=2 format=3]\n\n[ext_resource type=\"Script\" path=\"%s\" id=\"1\"]\n\n[resource]\nscript = ExtResource(\"1\")\n" % (save + "/evil.gd")
	write_text(save + "/evil.tres", tres)
	write_text(save + "/evil.json.tres", tres)
	var tscn := "[gd_scene load_steps=2 format=3]\n\n[ext_resource type=\"Script\" path=\"%s\" id=\"1\"]\n\n[node name=\"Evil\" type=\"Node\"]\nscript = ExtResource(\"1\")\n" % (save + "/evil.gd")
	write_text(save + "/evil.tscn", tscn)
	write_text(save + "/evil.res", tres)
	write_text(save + "/evil.pck", "GDPC not really a pack")
	# A profile whose fields point at the scripts.
	var data = JSON.parse_string(read_text(profile_file(save, "Mari")))
	if data is Dictionary:
		var r := replace_string(data, "Mari", "Evi")
		var d2 = r[0]
		d2["avatar_resource"] = save + "/evil.tres"
		d2["script"] = save + "/evil.gd"
		write_text(save + "/evi.json", JSON.stringify(d2))
	var c2 = boot(env)
	for p in c2.start_screen()["profiles"]:
		if bool(p.get("readable", false)):
			c2.select_profile(p["id"])
			run(c2, 1.0)
			c2.pause()
			c2.pause_select("switch_player")
	c2.select_profile(id)
	run(c2, 1.0)
	c2.request_quit()
	expect(not FileAccess.file_exists(marker), "a script from the save folder was executed")
	return done()


# ------------------------------------------------------------------ SEC-006

func t_sec006():
	var env := new_env()
	var ids := _two_profiles(env)
	var save: String = env["exe_dir"] + "/save"
	var jaan_main := profile_file(save, "Jaan")
	var mari_main := profile_file(save, "Mari")
	write_text(mari_main, "broken")
	write_text(_bak(mari_main), "broken")
	var core = boot(env)
	expect(core.select_profile(ids["jaan"]), "Jaan opens")
	# make sure Jaan has a backup before deleting
	core.name_horse(horse_of_type(core, "pony")["id"], "Täht")
	run(core, 3.0)
	expect(FileAccess.file_exists(_bak(jaan_main)), "Jaan has a backup file")
	open_settings(core)
	expect(core.request_delete_profile(ids["jaan"]), "request delete")
	expect(core.confirm_delete(), "confirm delete")
	expect(not FileAccess.file_exists(jaan_main), "deleted profile file is gone")
	expect(not FileAccess.file_exists(_bak(jaan_main)), "deleted profile's backup is gone too")
	core.request_quit()
	var c2 = boot(env)
	c2.request_quit()
	var rikutud := files_in(save).filter(func(f): return f.ends_with(".rikutud"))
	expect(rikutud.size() >= 1, ".rikutud file must be kept until a parent removes it")
	var found := false
	for k in texts():
		if texts()[k].find(".rikutud") != -1:
			found = true
	expect(found, "the settings must tell the parent about .rikutud files (no text mentions .rikutud)")
	return done()


# ------------------------------------------------------------------ NFR-006

func t_nfr006():
	var env := new_env()
	var core = boot(env)
	new_game(core, "Mari", "7-9")
	lead(core, "stall")
	finish_care(core, "brush")
	pass_gate(core, "arena", true)
	open_settings(core)
	core.set_setting("graphics_quality", "low")
	core.close_settings()
	core.write_log("acceptance test log line")
	run(core, 3.0)
	core.request_quit()
	expect_eq(all_files(env["documents_dir"]).size(), 0, "files written to Documents although the game folder is writable: %s" % str(all_files(env["documents_dir"])))
	expect(all_files(env["exe_dir"]).size() > 0, "nothing written to the game folder")
	return done()
