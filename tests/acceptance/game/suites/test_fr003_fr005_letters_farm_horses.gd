extends "res://tests/acceptance/game/suite.gd"
## FR-003 letter case, FR-004 farm and movement, FR-005 starting horses.


func define() -> void:
	test("FR-003 / AC-1: with CAPITAL letters every game text is upper case, including Õ Ä Ö Ü Š Ž", "t_fr003_ac1")
	test("FR-003 / AC-2: with small print letters texts keep normal case in the print font", "t_fr003_ac2")
	test("FR-003 / AC-3: with joined-up letters the handwriting font has every character of every game text", "t_fr003_ac3")
	test("FR-003 / AC-4: a parent's letter-case change applies at once and is saved in the profile", "t_fr003_ac4")
	test("FR-004 / AC-1: arrow keys, WASD and the gamepad are mapped to movement", "t_fr004_ac1", false)
	test("FR-004 / AC-2: ages 3-6 reach any place from the Where shall we go menu without steering", "t_fr004_ac2")
	test("FR-005 / AC-1: a new profile has a pony and a horse in their own stalls and is asked to name both", "t_fr005_ac1")
	test("FR-005 / AC-2: horse names follow the profile-name rules and show on the stall sign", "t_fr005_ac2")
	test("FR-005 / AC-3: at least 6 real coat colours with Estonian names and voice", "t_fr005_ac3")
	test("FR-005 / AC-4: horse name and colour are the same after quitting and resuming", "t_fr005_ac4")


func t_fr003_ac1():
	var core = boot(new_env())
	new_game(core, "Mari", "3-4", {"letter_case": "upper"})
	expect_eq(core.format_case("õun äike öö üks šokk žürii", "upper"), "ÕUN ÄIKE ÖÖ ÜKS ŠOKK ŽÜRII", "upper-case conversion")
	var checked := 0
	var t := texts()
	for key in t:
		var v: String = t[key]
		if v.find("{") != -1:
			continue
		checked += 1
		if not expect_eq(core.text(key), v.to_upper(), "text %s in CAPITALS" % key):
			break
	expect(checked > 0, "no texts checked")
	return done()


func t_fr003_ac2():
	var core = boot(new_env())
	new_game(core, "Mari", "7-9", {"letter_case": "lower"})
	var t := texts()
	for key in t:
		var v: String = t[key]
		if v.find("{") != -1:
			continue
		if not expect_eq(core.text(key), v, "text %s in normal case" % key):
			break
	var print_font: String = core.font_path("lower")
	expect(print_font != "" and FileAccess.file_exists(print_font), "print font file missing: " + print_font)
	expect_eq(core.font_path("upper"), print_font, "CAPITALS and small letters both use the print font")
	expect(core.font_path("cursive") != print_font, "joined-up letters need the handwriting font, not the print font")
	return done()


func t_fr003_ac3():
	var core = boot(new_env())
	var path: String = core.font_path("cursive")
	expect(path != "" and FileAccess.file_exists(path), "handwriting font missing: " + path)
	var font := FontFile.new()
	var err := font.load_dynamic_font(path)
	expect_eq(err, OK, "loading the handwriting font")
	var chars := {}
	var t := texts()
	expect(t.size() > 0, "texts.csv is empty")
	for key in t:
		var v: String = t[key]
		for i in v.length():
			var c := v.unicode_at(i)
			if c > 32:
				chars[c] = true
	for d in "0123456789":
		chars[d.unicode_at(0)] = true
	var missing := []
	for c in chars:
		if not font.has_char(c):
			missing.append(String.chr(c))
	expect(missing.is_empty(), "handwriting font lacks: " + "".join(PackedStringArray(missing)))
	expect_eq(core.format_case("Õie ja Žanna", "cursive"), "Õie ja Žanna", "joined-up letters keep the text as written")
	return done()


func t_fr003_ac4():
	var env := new_env()
	var core = boot(env)
	var id := new_game(core, "Mari", "7-9", {"letter_case": "lower"})
	var key := ""
	var t := texts()
	for k in t:
		if t[k].find("{") == -1 and t[k] != t[k].to_upper():
			key = k
			break
	expect(key != "", "no text with lower-case letters")
	open_settings(core)
	expect(core.set_setting("letter_case", "upper"), "set_setting letter_case")
	core.close_settings()
	expect_eq(core.text(key), t[key].to_upper(), "text right after closing settings")
	run(core, 2.0)
	core = restart(core, env)
	core.select_profile(id)
	expect_eq(core.profile().get("letter_case", ""), "upper", "letter case saved in the profile")
	expect_eq(core.text(key), t[key].to_upper(), "text after resuming")
	return done()


func _has_key(action: String, keys: Array) -> Array:
	var found := []
	if not InputMap.has_action(action):
		fail("input action %s missing from project.godot" % action)
		return found
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			for k in keys:
				if e.keycode == k or e.physical_keycode == k:
					found.append(k)
	return found


func _has_joypad(action: String) -> bool:
	if not InputMap.has_action(action):
		return false
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadMotion or e is InputEventJoypadButton:
			return true
	return false


func t_fr004_ac1():
	var want := {"move_up": [KEY_UP, KEY_W], "move_down": [KEY_DOWN, KEY_S], "move_left": [KEY_LEFT, KEY_A], "move_right": [KEY_RIGHT, KEY_D]}
	for action in want:
		var found := _has_key(action, want[action])
		expect_eq(found.size(), 2, "%s keys (arrow and WASD) found %s" % [action, str(found)])
		expect(_has_joypad(action), "%s has no gamepad mapping" % action)
	return done()


func t_fr004_ac2():
	for age in SMALL:
		var core = boot(new_env())
		new_game(core, "Mari", age)
		var opts: Array = core.where_to_go_options()
		var sorted := opts.duplicate()
		sorted.sort()
		expect_eq(sorted, ["arena", "meadow", "paddock", "stall"], "Where shall we go places for " + age)
		for place in ["meadow", "stall", "arena", "paddock"]:
			expect(core.travel_to(place), "travel_to %s refused" % place)
			for i in 60:
				if core.location() == place:
					break
				core.advance(1.0)
			expect_eq(core.location(), place, "arrived without steering (%s)" % age)
	var older = boot(new_env())
	new_game(older, "Jaan", "10-12")
	expect_eq(older.where_to_go_options().size(), 0, "the picture menu is only for ages 3-6")
	return done()


func t_fr005_ac1():
	var core = boot(new_env())
	create(core, "Mari", "5-6")
	var hs: Array = core.horses()
	expect_eq(hs.size(), 2, "horses of a new profile")
	var types := hs.map(func(h): return h["type"])
	types.sort()
	expect_eq(types, ["horse", "pony"], "one pony and one horse")
	expect(hs[0]["stall"] != hs[1]["stall"], "each horse in its own stall")
	var pending: Array = core.horses_needing_name()
	expect_eq(pending.size(), 2, "the game asks a name for both")
	for id in pending:
		var suggestion: String = core.suggested_horse_name(id)
		expect(suggestion != "", "suggested name for " + str(id))
		var r: Dictionary = core.name_horse(id, suggestion)
		expect(bool(r["ok"]), "taking the suggestion with one press: " + str(r))
		for h in core.horses():
			if h["id"] == id:
				expect_eq(h["name"], suggestion, "name on the stall sign")
	expect_eq(core.horses_needing_name().size(), 0, "no horse left without a name")
	return done()


func t_fr005_ac2():
	var core = boot(new_env())
	create(core, "Mari", "7-9")
	var h := horse_of_type(core, "pony")
	for good in ["Tuisk", "Õnne-Täht", "Väike Žiguli"]:
		var r: Dictionary = core.name_horse(h["id"], good)
		expect(bool(r["ok"]), "valid horse name rejected: " + good)
		for x in core.horses():
			if x["id"] == h["id"]:
				expect_eq(x["name"], good, "name on the sign")
	var bad := {"": "empty", "Tuisk2": "invalid_chars", "Abcdefghijklmnopqrstu": "too_long", "<b>": "invalid_chars"}
	for name in bad:
		var r2: Dictionary = core.name_horse(h["id"], name)
		expect(not bool(r2["ok"]), "invalid horse name accepted: " + name)
		expect_eq(r2.get("reason", ""), bad[name], "reason for " + name)
		expect_text_key(r2.get("message_key", ""), "explanation for horse name " + name)
	for x in core.horses():
		if x["id"] == h["id"]:
			expect_eq(x["name"], "Väike Žiguli", "rejected names do not replace the name")
	return done()


func t_fr005_ac3():
	var core = boot(new_env())
	create(core, "Mari", "7-9")
	var coats: Array = core.coat_colors()
	expect(coats.size() >= 6, "at least 6 coat colours")
	var names := []
	for c in coats:
		expect_text_key(c.get("name_key", ""), "coat colour " + str(c.get("id")))
		names.append(texts().get(c.get("name_key", ""), "").to_lower().strip_edges())
	for want in ["kõrb", "raudjas", "hallik", "kõrvik", "must", "valge"]:
		expect(names.has(want), "coat colour %s missing; have %s" % [want, str(names)])
	var h := horse_of_type(core, "horse")
	expect(core.set_coat(h["id"], coats[3]["id"]), "set_coat")
	for x in core.horses():
		if x["id"] == h["id"]:
			expect_eq(x["coat"], coats[3]["id"], "chosen coat")
	return done()


func t_fr005_ac4():
	var env := new_env()
	var core = boot(env)
	var id := create(core, "Mari", "7-9")
	var coats: Array = core.coat_colors()
	var hs: Array = core.horses()
	core.name_horse(hs[0]["id"], "Tuisk")
	core.name_horse(hs[1]["id"], "Pätu")
	core.set_coat(hs[0]["id"], coats[1]["id"])
	core.set_coat(hs[1]["id"], coats[4]["id"])
	run(core, 3.0)
	core = restart(core, env)
	core.select_profile(id)
	var by_id := {}
	for x in core.horses():
		by_id[x["id"]] = x
	expect_eq(by_id.get(hs[0]["id"], {}).get("name", ""), "Tuisk", "first horse name after resuming")
	expect_eq(by_id.get(hs[1]["id"], {}).get("name", ""), "Pätu", "second horse name after resuming")
	expect_eq(by_id.get(hs[0]["id"], {}).get("coat", ""), coats[1]["id"], "first horse coat after resuming")
	expect_eq(by_id.get(hs[1]["id"], {}).get("coat", ""), coats[4]["id"], "second horse coat after resuming")
	return done()
