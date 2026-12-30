extends "res://tests/acceptance/game/suite.gd"
## FR-025 parent gate, FR-026 parent settings, FR-027 play-time reminder, FR-028 math overview, FR-029 pause,
## SEC-005 deletion only behind the gate.


func define() -> void:
	test("FR-025 / AC-1: the gear opens a multiplication a × b with a, b in 6-9, typed in, never read aloud", "t_fr025_ac1")
	test("FR-025 / AC-2: the right answer opens settings; a wrong one returns to where the player was and the next gate has a new task", "t_fr025_ac2")
	test("FR-026 / AC-1: changing the age group saves it and restarts math at stage 1; horses, awards and courses stay", "t_fr026_ac1")
	test("FR-026 / AC-2: letter case and read-aloud changes apply at once and are saved in the profile", "t_fr026_ac2")
	test("FR-026 / AC-3: graphics quality and full screen apply without restart and are saved for the computer", "t_fr026_ac3")
	test("FR-026 / AC-4: deleting a profile needs a second confirmation and removes its file and backup", "t_fr026_ac4")
	test("FR-026 / AC-5: on first start the graphics quality is medium", "t_fr026_ac5")
	test("FR-027 / AC-1: reminder options off, 15, 30, 45, 60 minutes; off by default", "t_fr027_ac1")
	test("FR-027 / AC-2: after 30 minutes the horse says it wants to rest, the game saves, offers End game, going on needs the parent gate", "t_fr027_ac2")
	test("FR-028 / AC-1: math progress shows age group, stage and its name, tasks solved, last-20 percent and play time per profile", "t_fr028_ac1")
	test("FR-029 / AC-1: Esc or the gamepad menu pauses (bars and play time stop) with Continue, Controls, Switch player and Exit, each with a picture", "t_fr029_ac1")
	test("FR-029 / AC-2: Switch player and Exit save the profile and open the start screen or close the game", "t_fr029_ac2")
	test("SEC-005: settings and profile deletion are only reachable through the parent gate", "t_sec005")


func t_fr025_ac1():
	var core = boot(new_env())
	new_game(core, "Mari", "3-4")
	expect_eq(core.profile()["read_aloud"], true, "read-aloud on")
	var pairs := {}
	for i in 40:
		core.drain_events()
		var g: Dictionary = core.open_parent_gate()
		expect_eq(core.screen(), "parent_gate", "parent gate screen")
		var a := int(g.get("a", 0))
		var b := int(g.get("b", 0))
		expect(a >= 6 and a <= 9 and b >= 6 and b <= 9, "factors must be 6-9, got %d × %d" % [a, b])
		expect(not g.has("choices") or g["choices"].is_empty(), "the answer must be typed, not chosen")
		expect_eq(events_of(core.drain_events(), "say").size(), 0, "the parent task must not be read aloud")
		pairs["%d×%d" % [a, b]] = true
		core.answer_parent_gate("0")
	expect(pairs.size() >= 4, "factors must be random, got %s" % str(pairs.keys()))
	return done()


func t_fr025_ac2():
	var core = boot(new_env())
	new_game(core, "Mari", "7-9")
	lead(core, "stall")
	var g1: Dictionary = core.open_parent_gate()
	expect(not core.answer_parent_gate(str(int(g1["a"]) * int(g1["b"]) + 1)), "wrong answer accepted")
	expect_eq(core.screen(), "farm", "back to where the player was")
	expect_eq(core.location(), "stall", "same place")
	var prev := "%s×%s" % [g1["a"], g1["b"]]
	for i in 10:
		var g: Dictionary = core.open_parent_gate()
		var cur := "%s×%s" % [g["a"], g["b"]]
		expect(cur != prev, "the next gate must have a new task (%s twice)" % cur)
		prev = cur
		core.answer_parent_gate("1")
	var g2: Dictionary = core.open_parent_gate()
	expect(core.answer_parent_gate(str(int(g2["a"]) * int(g2["b"]))), "right answer refused")
	expect_eq(core.screen(), "settings", "settings open")
	core.close_settings()
	core.pause()
	core.pause_select("switch_player")
	var g3: Dictionary = core.open_parent_gate()
	core.answer_parent_gate(str(int(g3["a"]) * int(g3["b"]) + 3))
	expect_eq(core.screen(), "start", "wrong answer on the start screen returns to it")
	return done()


func t_fr026_ac1():
	var env := new_env()
	var core = boot(env)
	var id := new_game(core, "Mari", "5-6")
	for i in 11:
		pass_gate(core, "arena", true)
	expect_eq(int(core.math_progress()["stage"]), 2, "on stage 2 before the change")
	refill(core)
	if core.rider_state().get("mounted", false) == false:
		core.mount()
	core.start_course("pony")
	ride(core, ["clean", "clean", "clean", "clean"])
	var horses_before := var_to_str(core.horses())
	var awards_before := var_to_str(core.awards())
	expect(core.course_unlocked("meadow"), "meadow open before the change")
	open_settings(core)
	expect(core.set_setting("age_group", "10-12"), "change age group")
	core.close_settings()
	var mp: Dictionary = core.math_progress()
	expect_eq(mp.get("age_group", ""), "10-12", "math age group")
	expect_eq(int(mp.get("stage", 0)), 1, "math restarts at stage 1")
	expect_eq(var_to_str(core.horses()), horses_before, "horses kept")
	expect_eq(var_to_str(core.awards()), awards_before, "awards kept")
	expect(core.course_unlocked("meadow"), "courses kept")
	run(core, 2.0)
	core = restart(core, env)
	core.select_profile(id)
	expect_eq(core.profile().get("age_group", ""), "10-12", "age group saved")
	var t := open_gate(core, "arena")
	expect_eq(t.get("age_group", ""), "10-12", "tasks from the new group")
	expect_eq(int(t.get("stage", 0)), 1, "tasks from stage 1")
	return done()


func t_fr026_ac2():
	var env := new_env()
	var core = boot(env)
	var id := new_game(core, "Jaan", "7-9")
	expect_eq(core.profile()["read_aloud"], false, "read-aloud off at start")
	open_settings(core)
	expect(core.set_setting("read_aloud", true), "turn read-aloud on")
	expect(core.set_setting("letter_case", "cursive"), "change letter case")
	expect_eq(core.settings().get("read_aloud", false), true, "read-aloud on at once")
	core.close_settings()
	expect_eq(core.profile().get("letter_case", ""), "cursive", "letter case at once")
	open_gate(core, "arena")
	expect(events_of(core.drain_events(), "say").size() > 0, "read-aloud works at once")
	run(core, 2.0)
	core = restart(core, env)
	core.select_profile(id)
	expect_eq(core.profile().get("read_aloud", false), true, "read-aloud saved in the profile")
	expect_eq(core.profile().get("letter_case", ""), "cursive", "letter case saved in the profile")
	return done()


func t_fr026_ac3():
	var env := new_env()
	var core = boot(env)
	new_game(core, "Mari", "7-9")
	open_settings(core)
	for q in ["low", "high", "medium", "low"]:
		expect(core.set_setting("graphics_quality", q), "set quality " + q)
		expect_eq(core.settings().get("graphics_quality", ""), q, "quality applies without restart")
	expect(core.set_setting("fullscreen", false), "window mode")
	expect_eq(core.settings().get("fullscreen", true), false, "window mode applies without restart")
	core.close_settings()
	core.pause()
	core.pause_select("switch_player")
	new_game(core, "Jaan", "7-9")
	open_settings(core)
	expect_eq(core.settings().get("graphics_quality", ""), "low", "quality is a computer setting, shared by profiles")
	expect_eq(core.settings().get("fullscreen", true), false, "window mode is a computer setting")
	core.close_settings()
	core = restart(core, env)
	var c2 = core
	new_game(c2, "Kati", "7-9")
	open_settings(c2)
	expect_eq(c2.settings().get("graphics_quality", ""), "low", "quality saved on this computer")
	return done()


func t_fr026_ac4():
	var env := new_env()
	var core = boot(env)
	var mari := new_game(core, "Mari", "7-9")
	core.name_horse(horse_of_type(core, "pony")["id"], "Tuisk")
	run(core, 3.0)
	core.pause()
	core.pause_select("switch_player")
	new_game(core, "Jaan", "7-9")
	run(core, 3.0)
	var save: String = core.save_dir()
	var main := profile_file(save, "Mari")
	expect(FileAccess.file_exists(main + ".bak"), "Mari has a backup")
	open_settings(core)
	expect(core.request_delete_profile(mari), "request delete")
	expect_eq(core.screen(), "confirm_delete", "second confirmation screen")
	core.cancel_delete()
	expect(FileAccess.file_exists(main), "cancel must not delete")
	expect(core.request_delete_profile(mari), "request delete again")
	expect(core.confirm_delete(), "confirm delete")
	expect(not FileAccess.file_exists(main), "profile file deleted")
	expect(not FileAccess.file_exists(main + ".bak"), "backup deleted")
	core = restart(core, env)
	var names := []
	for p in core.start_screen()["profiles"]:
		names.append(p["name"])
	expect_eq(names, ["Jaan"], "deleted profile gone from the start screen")
	return done()


func t_fr026_ac5():
	var core = boot(new_env())
	new_game(core, "Mari", "7-9")
	open_settings(core)
	expect_eq(core.settings().get("graphics_quality", ""), "medium", "default graphics quality")
	return done()


func t_fr027_ac1():
	var core = boot(new_env())
	new_game(core, "Mari", "7-9")
	var opts: Array = core.reminder_options()
	expect_eq(opts.map(func(x): return int(x)), [0, 15, 30, 45, 60], "reminder options")
	open_settings(core)
	expect_eq(int(core.settings().get("reminder_minutes", -1)), 0, "reminder off by default")
	core.close_settings()
	lead(core, "stall")
	core.drain_events()
	var reminded := false
	for i in 65 * 60:
		core.advance(1.0)
		if i % 60 == 0:
			refill(core)
			if events_of(core.drain_events(), "reminder").size() > 0:
				reminded = true
	expect(not reminded and core.screen() == "farm", "no reminder when it is off")
	return done()


func t_fr027_ac2():
	var core = boot(new_env())
	var id := new_game(core, "Mari", "7-9")
	var horse := horse_of_type(core, "horse")
	core.name_horse(horse["id"], "Tuisk")
	core.select_horse(horse["id"])
	open_settings(core)
	expect(core.set_setting("reminder_minutes", 30), "set reminder 30")
	core.close_settings()
	lead(core, "stall")
	core.drain_events()
	var ev := {}
	var at := -1.0
	for i in 31 * 60:
		core.advance(1.0)
		if i % 60 == 0:
			refill(core)
		for e in core.drain_events():
			if e.get("type", "") == "reminder" and ev.is_empty():
				ev = e
				at = i + 1.0
		if not ev.is_empty():
			break
	expect(not ev.is_empty(), "no reminder after 30 minutes")
	expect(at >= 29 * 60, "reminder too early: %s s" % at)
	expect_eq(core.screen(), "reminder", "reminder screen")
	expect(str(ev.get("text", "")).find("Tuisk") != -1, "the horse must say it wants to rest: " + str(ev.get("text", "")))
	expect_text_key(ev.get("key", ""), "reminder text")
	var ids: Array = core.reminder_menu().map(func(x): return x.get("id", ""))
	expect(ids.has("end_game"), "End game button offered")
	var snap = snapshot_boot(core, id)
	expect(snap.horses().any(func(h): return h["name"] == "Tuisk"), "the game saved at the reminder")
	core.reminder_select("continue")
	expect_eq(core.screen(), "parent_gate", "going on needs the parent gate")
	var g: Dictionary = core.open_parent_gate()
	core.answer_parent_gate(str(int(g["a"]) * int(g["b"])))
	expect(core.screen() == "farm" or core.screen() == "settings", "back to the game after the parent gate, got " + core.screen())
	var c2 = boot(new_env())
	new_game(c2, "Jaan", "7-9")
	open_settings(c2)
	c2.set_setting("reminder_minutes", 15)
	c2.close_settings()
	for i in 16 * 60:
		c2.advance(1.0)
		if c2.screen() == "reminder":
			break
	expect_eq(c2.screen(), "reminder", "15-minute reminder")
	c2.reminder_select("end_game")
	expect_eq(c2.screen(), "quit", "End game closes the game")
	return done()


func t_fr028_ac1():
	var env := new_env()
	var core = boot(env)
	new_game(core, "Mari", "7-9")
	var pattern := []
	for i in 5:
		pattern.append_array([true, true, true, false])
	for ok in pattern:
		pass_gate(core, "arena", ok)
	var play := float(core.math_progress()["stage_play_time"])
	core.pause()
	core.pause_select("switch_player")
	new_game(core, "Jaan", "13+")
	open_settings(core)
	var ov: Array = core.math_overview()
	var by_name := {}
	for row in ov:
		by_name[row.get("name", "")] = row
	expect(by_name.has("Mari") and by_name.has("Jaan"), "every profile listed: " + str(by_name.keys()))
	var m: Dictionary = by_name.get("Mari", {})
	expect_eq(m.get("age_group", ""), "7-9", "age group")
	expect_eq(int(m.get("stage", 0)), 1, "current stage")
	expect_text_key(m.get("stage_name_key", ""), "stage name")
	expect_eq(int(m.get("solved", 0)), 20, "tasks solved")
	expect_near(m.get("recent20_percent", -1), 75.0, 0.5, "right share of the last 20")
	expect(float(m.get("total_play_time", 0.0)) >= play - 1.0 and play > 0.0, "total play time %s vs %s" % [m.get("total_play_time"), play])
	expect_eq(by_name.get("Jaan", {}).get("age_group", ""), "13+", "second profile's age group")
	return done()


func t_fr029_ac1():
	var core = boot(new_env())
	new_game(core, "Mari", "5-6")
	lead(core, "stall")
	var esc := false
	var pad := false
	if InputMap.has_action("pause"):
		for e in InputMap.action_get_events("pause"):
			if e is InputEventKey and (e.keycode == KEY_ESCAPE or e.physical_keycode == KEY_ESCAPE):
				esc = true
			if e is InputEventJoypadButton and (e.button_index == JOY_BUTTON_START or e.button_index == JOY_BUTTON_BACK or e.button_index == JOY_BUTTON_GUIDE):
				pad = true
	expect(esc, "Esc must pause (input action 'pause')")
	expect(pad, "the gamepad menu button must pause (input action 'pause')")
	var bars: Dictionary = core.bars()
	var time := float(core.math_progress()["stage_play_time"])
	expect(core.pause(), "pause")
	expect_eq(core.screen(), "pause", "pause screen")
	var menu: Array = core.pause_menu()
	var ids := menu.map(func(x): return x.get("id", ""))
	for want in ["continue", "controls", "switch_player", "quit"]:
		expect(ids.has(want), "pause menu needs " + want)
	for item in menu:
		var icon: String = str(item.get("icon", ""))
		expect(icon != "" and (ResourceLoader.exists(icon) or FileAccess.file_exists(icon)), "menu item %s has no picture" % item.get("id"))
	run(core, 600.0)
	var after: Dictionary = core.bars()
	for b in BARS:
		expect_near(after[b], float(bars[b]), 0.001, "bar %s changed during pause" % b)
	expect_near(core.math_progress()["stage_play_time"], time, 0.001, "play time ran during pause")
	core.pause_select("continue")
	expect_eq(core.screen(), "farm", "Continue returns to the game")
	return done()


func t_fr029_ac2():
	var core = boot(new_env())
	var id := new_game(core, "Mari", "7-9")
	lead(core, "stall")
	core.debug_set_bar(core.selected_horse(), "mood", 42.0)
	core.pause()
	core.pause_select("switch_player")
	expect_eq(core.screen(), "start", "switch player opens the start screen")
	var snap = snapshot_boot(core, id)
	expect_near(snap.bars().get("mood"), 42.0, 0.01, "profile saved on Switch player")
	core.select_profile(id)
	core.debug_set_bar(core.selected_horse(), "mood", 24.0)
	core.pause()
	core.pause_select("quit")
	expect_eq(core.screen(), "quit", "Exit closes the game")
	var snap2 = snapshot_boot(core, id)
	expect_near(snap2.bars().get("mood"), 24.0, 0.01, "profile saved on Exit")
	return done()


func t_sec005():
	var env := new_env()
	var core = boot(env)
	var mari := new_game(core, "Mari", "7-9")
	run(core, 3.0)
	var main := profile_file(core.save_dir(), "Mari")
	expect(not core.set_setting("age_group", "13+"), "set_setting must be refused outside settings")
	expect_eq(core.profile().get("age_group", ""), "7-9", "age group unchanged")
	expect(not core.request_delete_profile(mari), "delete must be refused without the parent gate")
	expect(not core.confirm_delete(), "confirm without a request must be refused")
	expect(FileAccess.file_exists(main), "profile file still there")
	var g: Dictionary = core.open_parent_gate()
	core.answer_parent_gate(str(int(g["a"]) * int(g["b"]) + 1))
	expect(not core.request_delete_profile(mari), "delete must be refused after a wrong gate answer")
	expect(FileAccess.file_exists(main), "profile file still there after a wrong answer")
	return done()
