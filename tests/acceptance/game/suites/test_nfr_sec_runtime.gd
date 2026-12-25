extends "res://tests/acceptance/game/suite.gd"
## Runtime checks for NFR-003 (input), NFR-014 (robustness) and SEC-004 (logs).

const NAME := "Ülle-Mai"


func define() -> void:
	test("NFR-003: every menu works with keyboard only and with gamepad only (ui actions mapped)", "t_nfr003_input", false)
	test("NFR-014: bad input never crashes the game, shows no technical error and keeps the saved progress", "t_nfr014")
	test("SEC-004: logs stay in the game folder, never hold profile names, at most 1 MB each, oldest removed", "t_sec004")


func t_nfr003_input():
	for action in ["ui_accept", "ui_cancel", "ui_up", "ui_down", "ui_left", "ui_right"]:
		var key := false
		var pad := false
		if InputMap.has_action(action):
			for e in InputMap.action_get_events(action):
				if e is InputEventKey:
					key = true
				if e is InputEventJoypadButton or e is InputEventJoypadMotion:
					pad = true
		expect(key, "%s has no keyboard mapping" % action)
		expect(pad, "%s has no gamepad mapping" % action)
	for action in ["jump"]:
		var space := false
		var a := false
		if InputMap.has_action(action):
			for e in InputMap.action_get_events(action):
				if e is InputEventKey and (e.keycode == KEY_SPACE or e.physical_keycode == KEY_SPACE):
					space = true
				if e is InputEventJoypadButton and e.button_index == JOY_BUTTON_A:
					a = true
		expect(space, "jump must be the space bar (FR-014)")
		expect(a, "jump must be gamepad A (FR-014)")
	return done()


func t_nfr014():
	var env := new_env()
	var core = boot(env)
	var id := new_game(core, NAME, "7-9")
	lead(core, "stall")
	run(core, 3.0)
	var before := var_to_str(core.horses())
	expect(not core.travel_to("kuu"), "unknown place accepted")
	expect(not core.lead_horse_to("../../etc"), "unknown place accepted")
	expect(not core.feed("kivi"), "unknown food accepted")
	expect(not core.begin_care("lendamine"), "unknown care action accepted")
	expect(not core.select_horse("no-such-horse"), "unknown horse accepted")
	expect(not core.set_coat(core.selected_horse(), "lilla-täpiline"), "unknown coat accepted")
	expect(not core.select_profile("no-such-profile"), "unknown profile accepted")
	expect(not bool(core.name_horse("no-such-horse", "Tuisk").get("ok", true)), "naming an unknown horse accepted")
	core.ride_input("jump")
	core.answer_choice(99)
	core.answer_typed("💥; DROP TABLE")
	core.pause_select("no-such-item")
	var t := open_gate(core, "arena")
	var r: Dictionary = core.answer_typed("abc")
	expect(not bool(r.get("correct", true)), "text answer must not be right")
	r = core.answer_choice(-5)
	expect(not bool(r.get("correct", true)), "negative choice must not be right")
	expect_eq(core.screen(), "gate", "the task stays open after bad input")
	solve(core, true)
	var technical := RegEx.create_from_string("(?i)error|exception|null|stack|traceback|\\.gd\\b")
	for e in core.drain_events():
		var k: String = str(e.get("key", ""))
		if k != "":
			expect(technical.search(texts().get(k, "")) == null, "technical text shown to the child: " + texts().get(k, ""))
	core.request_quit()
	var c2 = boot(env)
	expect(c2.select_profile(id), "saved profile still loads")
	expect_eq(var_to_str(c2.horses()), before, "horses unchanged by bad input")
	expect(int(c2.math_progress()["solved"]) >= 1, "progress kept")
	return done()


func _log_files(env: Dictionary) -> Array:
	var save: String = env["exe_dir"] + "/save"
	return all_files(env["exe_dir"]).filter(func(f): return not f.begins_with(save + "/"))


func t_sec004():
	var env := new_env()
	var core = boot(env)
	new_game(core, NAME, "7-9")
	core.select_profile("no-such-profile")
	core.write_log("profile %s could not do X" % NAME)
	core.write_log("FIRST-MARKER-%s" % "q7w8e9")
	var line := "x".repeat(1000)
	for i in 5000:
		core.write_log("%05d %s" % [i, line])
	core.write_log("LAST-MARKER-z1x2c3")
	run(core, 2.0)
	core.request_quit()
	var logs := _log_files(env)
	expect(logs.size() > 0, "no log file in the game folder")
	var first_seen := false
	var last_seen := false
	for f in logs:
		var bytes := FileAccess.get_file_as_bytes(f)
		var text := bytes.get_string_from_utf8()
		expect(text.find(NAME) == -1, "profile name in " + f)
		expect(bytes.size() <= 1048576, "file over 1 MB in the game folder: %s (%d bytes)" % [f, bytes.size()])
		if text.find("FIRST-MARKER-q7w8e9") != -1:
			first_seen = true
		if text.find("LAST-MARKER-z1x2c3") != -1:
			last_seen = true
	expect(last_seen, "newest log line missing from the game folder")
	expect(not first_seen, "the oldest log must be removed after 5 MB of logging")
	expect_eq(all_files(env["documents_dir"]).size(), 0, "logs written outside the game folder")
	return done()
