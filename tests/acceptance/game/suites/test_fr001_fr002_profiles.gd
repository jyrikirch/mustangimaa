extends "res://tests/acceptance/game/suite.gd"
## FR-001 profile selection, FR-002 profile creation, SEC-001 data minimisation.


func define() -> void:
	test("FR-001 / AC-1: with no profiles the game opens profile creation directly", "t_fr001_ac1")
	test("FR-001 / AC-2: start screen lists every profile with picture and name plus the New player button", "t_fr001_ac2")
	test("FR-001 / AC-3: choosing a profile resumes in the stall with Tuisk selected and the same bars", "t_fr001_ac3")
	test("FR-001 / AC-4: with 4 profiles there is no New player button and a spoken parent hint is shown", "t_fr001_ac4")
	test("FR-002 / AC-1: names of 1-20 letters, spaces or hyphens are accepted, others rejected kindly", "t_fr002_ac1")
	test("FR-002 / AC-2: a name that exists in another letter case is rejected with a message", "t_fr002_ac2")
	test("FR-002 / AC-3: boy or girl and at least 8 faces; the chosen picture shows on the start screen", "t_fr002_ac3")
	test("FR-002 / AC-4: five age groups, each with a picture", "t_fr002_ac4")
	test("FR-002 / AC-5: read-aloud defaults on for 3-6 and off for 7+", "t_fr002_ac5")
	test("FR-002 / AC-6: confirming creates the profile file and starts on the home farm", "t_fr002_ac6")
	test("SEC-001: only name, picture, age group, progress and settings are stored; the name hint suggests a nickname", "t_sec001")


func to_start(core) -> void:
	core.pause()
	core.pause_select("switch_player")
	expect_eq(core.screen(), "start", "switch player did not open the start screen")


func t_fr001_ac1():
	var core = boot(new_env())
	expect_eq(core.screen(), "profile_create", "screen with an empty save folder")
	expect_eq(core.start_screen()["profiles"].size(), 0, "profiles on an empty start screen")
	return done()


func t_fr001_ac2():
	var env := new_env()
	var core = boot(env)
	new_game(core, "Mari", "5-6")
	to_start(core)
	new_game(core, "Jaan", "7-9", {"gender": "boy"})
	core = restart(core, env)
	expect_eq(core.screen(), "start", "screen with 2 profiles")
	var s: Dictionary = core.start_screen()
	var names := []
	for p in s["profiles"]:
		names.append(p["name"])
		expect(p["avatar"] is Dictionary and p["avatar"].get("face", "") != "", "profile %s has no picture" % p["name"])
		expect(bool(p["readable"]), "profile %s not readable" % p["name"])
	names.sort()
	expect_eq(names, ["Jaan", "Mari"], "names on the start screen")
	expect_eq(s["new_player_button"], true, "New player button with 2 profiles")
	return done()


func t_fr001_ac3():
	var env := new_env()
	var core = boot(env)
	var id := new_game(core, "Liisa", "7-9")
	var horse := horse_of_type(core, "horse")
	expect(core.name_horse(horse["id"], "Tuisk")["ok"], "renaming the horse to Tuisk")
	core.select_horse(horse["id"])
	lead(core, "stall")
	var values := {"food": 61.0, "water": 52.0, "energy": 73.0, "clean": 44.0, "mood": 87.0}
	for b in values:
		core.debug_set_bar(horse["id"], b, values[b])
	core = restart(core, env)
	expect(core.select_profile(id), "select_profile")
	expect_eq(core.location(), "stall", "location after resuming")
	var sel: String = core.selected_horse()
	var sel_name := ""
	for h in core.horses():
		if h["id"] == sel:
			sel_name = h["name"]
	expect_eq(sel_name, "Tuisk", "selected horse after resuming")
	var bars: Dictionary = core.bars()
	for b in values:
		expect_near(bars.get(b), values[b], 0.01, "bar %s after resuming" % b)
	return done()


func t_fr001_ac4():
	var env := new_env()
	var core = boot(env)
	for n in ["Anna", "Berit", "Carmen", "Dora"]:
		if core.screen() != "profile_create" and core.screen() != "start":
			to_start(core)
		new_game(core, n, "5-6")
	core = restart(core, env)
	var s: Dictionary = core.start_screen()
	expect_eq(s["profiles"].size(), 4, "profiles shown")
	expect_eq(s["new_player_button"], false, "New player button with 4 profiles")
	expect(not core.begin_new_profile(), "begin_new_profile must be refused with 4 profiles")
	expect_text_key(s["message_key"], "4-profile hint")
	var txt: String = texts().get(s["message_key"], "").to_lower()
	expect(txt.find("seade") != -1 and txt.find("kustut") != -1, "hint must say a parent can delete a profile in settings: " + txt)
	return done()


func t_fr002_ac1():
	var core = boot(new_env())
	for good in ["Mari", "A", "Õie-Liis", "Žanna Šõ", "Ülle Ärni Öö", "Abcdefghijklmnopqrst"]:
		var r: Dictionary = core.validate_profile_name(good)
		expect(bool(r["ok"]), "valid name rejected: %s %s" % [good, str(r)])
	var bad := {"": "empty", "Abcdefghijklmnopqrstu": "too_long", "Mari1": "invalid_chars", "Mari!": "invalid_chars",
		"<script>": "invalid_chars", "../x": "invalid_chars", "Ma\nri": "invalid_chars", "Mari_": "invalid_chars"}
	for name in bad:
		var r2: Dictionary = core.validate_profile_name(name)
		expect(not bool(r2["ok"]), "invalid name accepted: %s" % name.c_escape())
		expect_eq(r2.get("reason", ""), bad[name], "reason for %s" % name.c_escape())
		expect_text_key(r2.get("message_key", ""), "explanation for %s" % name.c_escape())
	var r3: Dictionary = core.create_profile({"name": "Mari1", "gender": "girl", "face": core.avatar_options()["faces"][0]["id"],
		"age_group": "7-9", "letter_case": "lower", "read_aloud": false})
	expect(not bool(r3.get("ok", true)), "create_profile must refuse an invalid name")
	expect_eq(json_files(core.save_dir()).size(), 0, "no profile file for a refused name")
	return done()


func t_fr002_ac2():
	var env := new_env()
	var core = boot(env)
	new_game(core, "Mari", "5-6")
	to_start(core)
	core.begin_new_profile()
	var r: Dictionary = core.validate_profile_name("mari")
	expect(not bool(r["ok"]), "duplicate name in another case accepted")
	expect_eq(r.get("reason", ""), "duplicate", "reason")
	expect_text_key(r.get("message_key", ""), "duplicate name message")
	expect(r.get("message_key", "") != core.validate_profile_name("Mari1").get("message_key", ""),
		"duplicate name needs its own message (the name already exists)")
	return done()


func t_fr002_ac3():
	var env := new_env()
	var core = boot(env)
	var av: Dictionary = core.avatar_options()
	expect(av["genders"].has("boy") and av["genders"].has("girl"), "genders: " + str(av["genders"]))
	var faces: Array = av["faces"]
	expect(faces.size() >= 8, "at least 8 faces, got %d" % faces.size())
	var ids := {}
	var skins := {}
	var hairs := {}
	for f in faces:
		ids[f["id"]] = true
		skins[f["skin"]] = true
		hairs[f["hair"]] = true
	expect_eq(ids.size(), faces.size(), "face ids unique")
	expect(skins.size() >= 2, "faces differ in skin colour")
	expect(hairs.size() >= 2, "faces differ in hair")
	var face_id = faces[min(5, faces.size() - 1)]["id"]
	var id := create(core, "Kaur", "7-9", {"gender": "boy", "face": face_id})
	core = restart(core, env)
	for p in core.start_screen()["profiles"]:
		if p["id"] == id:
			expect_eq(p["avatar"].get("gender", ""), "boy", "avatar gender on start screen")
			expect_eq(p["avatar"].get("face", ""), face_id, "avatar face on start screen")
	return done()


func t_fr002_ac4():
	var core = boot(new_env())
	var groups: Array = core.age_groups()
	var ids := groups.map(func(g): return g["id"])
	expect_eq(ids, AGE_GROUPS, "age group ids")
	for g in groups:
		var icon: String = g.get("icon", "")
		expect(icon != "" and (ResourceLoader.exists(icon) or FileAccess.file_exists(icon)), "age group %s has no picture (%s)" % [g["id"], icon])
	return done()


func t_fr002_ac5():
	var core = boot(new_env())
	for g in SMALL:
		expect_eq(core.default_read_aloud(g), true, "read-aloud default for " + g)
	for g in OLDER:
		expect_eq(core.default_read_aloud(g), false, "read-aloud default for " + g)
	return done()


func t_fr002_ac6():
	var env := new_env()
	var core = boot(env)
	expect_eq(json_files(core.save_dir()).size(), 0, "profile files before creation")
	create(core, "Mari", "3-4")
	expect_eq(core.screen(), "farm", "screen after confirming the new profile")
	expect(["stall", "paddock", "arena", "meadow"].has(core.location()), "starts on the home farm, got " + str(core.location()))
	var files := json_files(core.save_dir())
	expect_eq(files.size(), 1, "profile files after creation")
	var p: Dictionary = core.profile()
	expect_eq(p.get("name", ""), "Mari", "profile name")
	expect_eq(p.get("age_group", ""), "3-4", "profile age group")
	expect_eq(p.get("letter_case", ""), "lower", "profile letter case")
	return done()


func t_sec001():
	var env := new_env()
	var core = boot(env)
	var hint: String = texts().get(core.name_hint_key(), "")
	expect_eq(hint.strip_edges().trim_suffix(".").trim_suffix("!"), "Võid kasutada hüüdnime", "name field hint")
	create(core, "Mari", "7-9", {"surname": "Tamm-Kask", "birth_date": "2019-05-17", "photo": "C:/pildid/mari.jpg", "voice": "mari.ogg"})
	name_horses(core)
	run(core, 3.0)
	core.request_quit()
	for f in all_files(env["exe_dir"]) + all_files(env["documents_dir"]):
		var content := read_text(f)
		for secret in ["Tamm-Kask", "2019-05-17", "mari.jpg", "mari.ogg"]:
			expect(content.find(secret) == -1, "%s stored in %s" % [secret, f])
	return done()
