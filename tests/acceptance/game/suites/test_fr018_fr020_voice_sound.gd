extends "res://tests/acceptance/game/suite.gd"
## FR-018 praise and encouragement, FR-019 read-aloud, FR-020 sound settings.


func define() -> void:
	test("FR-018 / AC-1: care, right answers, clean jumps and finished rides get spoken praise, at least 5 different lines", "t_fr018_ac1")
	test("FR-018 / AC-2: mistakes are never called wrong and there is no game over", "t_fr018_ac2")
	test("FR-018 / AC-3: first-time voice explanations for care, gate and riding, at most 15 s, skippable, only once", "t_fr018_ac3")
	test("FR-019 / AC-1: with read-aloud on new texts are spoken automatically; with it off they are not", "t_fr019_ac1")
	test("FR-019 / AC-3: the speaker button reads a text aloud even with read-aloud off", "t_fr019_ac3")
	test("FR-019 / AC-4: every spoken part of generated tasks has an Estonian voice file", "t_fr019_ac4")
	test("FR-019 / AC-5: a new text interrupts the one being read, voices never overlap", "t_fr019_ac5")
	test("FR-020 / AC-4: music, sound and voice volume 0-100 apply at once and are saved", "t_fr020_ac4")


func t_fr018_ac1():
	var core = boot(new_env())
	new_game(core, "Mari", "5-6")
	lead(core, "stall")
	core.drain_events()
	var keys := {}
	for i in 20:
		core.debug_set_bar(core.selected_horse(), "clean", 20.0)
		finish_care(core, "brush")
		run(core, 3.0)
		var p := events_of(core.drain_events(), "praise")
		expect(p.size() >= 1, "no praise after care action %d" % i)
		for e in p:
			keys[e.get("key", "")] = true
	expect(keys.size() >= 5, "at least 5 different praise lines, got %d" % keys.size())
	for k in keys:
		expect_text_key(k, "praise line")
	open_gate(core, "arena")
	core.drain_events()
	solve(core, true)
	expect(events_of(core.drain_events(), "praise").size() >= 1, "no praise for a right answer")
	_wait_location(core, "arena")
	refill(core)
	expect(bool(core.mount()["ok"]), "mount")
	core.start_course("pony")
	var r := ride(core, ["clean", "clean", "clean", "clean"])
	var praises := events_of(r["events"], "praise").size()
	expect(praises >= 5, "praise for 4 clean jumps and the finish, got %d" % praises)
	return done()


func t_fr018_ac2():
	var core = boot(new_env())
	new_game(core, "Mari", "5-6")
	var t := open_gate(core, "arena")
	for i in 3:
		core.answer_choice(wrong_index(t))
	core.answer_choice(correct_index(t))
	_wait_location(core, "arena")
	refill(core)
	core.mount()
	core.start_course("pony")
	var r := ride(core, ["none", "early", "late", "clean"])
	var evs: Array = r["events"] + core.drain_events()
	for e in evs:
		var k: String = str(e.get("key", ""))
		if k == "":
			continue
		var txt: String = texts().get(k, "").to_lower()
		var re := RegEx.create_from_string("\\bvale\\b|mäng läbi|kaotasid|kaotus")
		expect(re.search(txt) == null, "harsh wording in %s: %s" % [k, txt])
	expect(core.screen() != "game_over", "there is no game over")
	expect(not r["result"].is_empty(), "the ride still finishes after mistakes")
	return done()


func t_fr018_ac3():
	var core = boot(new_env())
	new_game(core, "Mari", "5-6")
	lead(core, "stall")
	core.debug_set_bar(core.selected_horse(), "clean", 30.0)
	core.drain_events()
	core.begin_care("brush")
	var ex := events_of(core.drain_events(), "explain").filter(func(e): return e.get("topic", "") == "care")
	expect_eq(ex.size(), 1, "care explained the first time")
	for e in ex:
		expect_text_key(e.get("key", ""), "care explanation")
		var secs := audio_length(voice_file(e.get("key", "")))
		expect(secs > 0.0 and secs <= 15.0, "explanation must last at most 15 s, got %s" % secs)
	core.skip_explanation()
	expect(core.speaking().is_empty(), "explanation not skipped")
	for i in 300:
		if float(core.care_stroke(true)) >= 1.0:
			break
	core.debug_set_bar(core.selected_horse(), "clean", 30.0)
	core.drain_events()
	core.begin_care("brush")
	expect_eq(events_of(core.drain_events(), "explain").filter(func(e): return e.get("topic", "") == "care").size(), 0, "care explained only once")
	for i in 300:
		if float(core.care_stroke(true)) >= 1.0:
			break
	lead(core, "paddock")
	core.drain_events()
	core.lead_horse_to("arena")
	for i in 60:
		if core.screen() == "gate":
			break
		core.advance(1.0)
	var gate_ex := events_of(core.drain_events(), "explain").filter(func(e): return e.get("topic", "") == "gate")
	expect_eq(gate_ex.size(), 1, "gate explained the first time")
	solve(core, true)
	_wait_location(core, "arena")
	refill(core)
	core.drain_events()
	core.mount()
	core.start_course("pony")
	run(core, 0.5, 0.1)
	var ride_ex := events_of(core.drain_events(), "explain").filter(func(e): return e.get("topic", "") == "riding")
	expect_eq(ride_ex.size(), 1, "riding explained the first time")
	for e in gate_ex + ride_ex:
		var l2 := audio_length(voice_file(e.get("key", "")))
		expect(l2 > 0.0 and l2 <= 15.0, "%s explanation length %s s" % [e.get("topic"), l2])
	return done()


func t_fr019_ac1():
	var on = boot(new_env())
	new_game(on, "Mari", "3-4")
	expect_eq(on.profile()["read_aloud"], true, "read-aloud on for 3-4")
	open_gate(on, "arena")
	expect(events_of(on.drain_events(), "say").size() > 0, "task not read aloud")
	var off = boot(new_env())
	new_game(off, "Jaan", "10-12")
	expect_eq(off.profile()["read_aloud"], false, "read-aloud off for 10-12")
	# Skip the one-time gate explanation so only automatic read-aloud is measured.
	open_gate(off, "arena")
	solve(off, true)
	off.drain_events()
	open_gate(off, "arena")
	expect_eq(events_of(off.drain_events(), "say").size(), 0, "texts read aloud although read-aloud is off")
	return done()


func t_fr019_ac3():
	var core = boot(new_env())
	new_game(core, "Jaan", "10-12")
	var t := open_gate(core, "arena")
	core.drain_events()
	var key: String = t.get("speech", [""])[0] if t.get("speech", []).size() > 0 else ""
	expect(key != "", "task has no speech keys")
	core.speak(key)
	var said: Array = events_of(core.drain_events(), "say").map(func(e): return e.get("key", ""))
	expect(said.has(key), "speaker button did not read the text")
	expect(core.speaking().has(key), "speaker text not playing")
	return done()


func t_fr019_ac4():
	var core = boot(new_env())
	var t_all := texts()
	var missing := {}
	for g in AGE_GROUPS:
		for s in range(1, core.stage_count(g) + 1):
			for i in 200:
				for key in core.generate_task(g, s).get("speech", []):
					if not t_all.has(key) or voice_file(key) == "":
						missing[key] = true
	expect(missing.is_empty(), "speech keys without text or voice file: %s" % str(missing.keys().slice(0, 20)))
	return done()


func t_fr019_ac5():
	var core = boot(new_env())
	new_game(core, "Mari", "5-6")
	var keys := texts().keys().filter(func(k): return voice_file(k) != "")
	expect(keys.size() >= 2, "need two voiced texts")
	if keys.size() < 2:
		return done()
	core.speak(keys[0])
	core.advance(0.1)
	core.speak(keys[1])
	var now: Array = core.speaking()
	expect_eq(now, [keys[1]], "only the newest text is playing")
	for i in 20:
		core.advance(0.1)
		expect(core.speaking().size() <= 1, "voices overlap")
	open_gate(core, "arena")
	for i in 20:
		core.advance(0.05)
		expect(core.speaking().size() <= 1, "voices overlap at the gate")
	return done()


func _bus_db(bus: String) -> float:
	var idx := AudioServer.get_bus_index(bus)
	if idx < 0:
		fail("audio bus %s missing" % bus)
		return 0.0
	return -1000.0 if AudioServer.is_bus_mute(idx) else AudioServer.get_bus_volume_db(idx)


func t_fr020_ac4():
	var env := new_env()
	var core = boot(env)
	var id := new_game(core, "Mari", "7-9")
	var map := {"volume_music": "Music", "volume_sfx": "SFX", "volume_voice": "Voice"}
	open_settings(core)
	for key in map:
		expect(core.set_setting(key, 100), "set %s 100" % key)
		var loud := _bus_db(map[key])
		expect(core.set_setting(key, 40), "set %s 40" % key)
		var mid := _bus_db(map[key])
		expect(mid < loud, "%s at 40 must be quieter than at 100 (%s vs %s dB)" % [key, mid, loud])
		expect(core.set_setting(key, 0), "set %s 0" % key)
		expect(_bus_db(map[key]) <= -60.0, "%s at 0 must be silent" % key)
		core.set_setting(key, 150)
		expect(float(core.settings()[key]) <= 100.0, "%s above 100 accepted" % key)
		expect(core.set_setting(key, 40), "set %s 40 again" % key)
	core.close_settings()
	run(core, 2.0)
	core = restart(core, env)
	core.select_profile(id)
	for key in map:
		expect_near(core.settings().get(key), 40.0, 0.5, "%s saved" % key)
	return done()
