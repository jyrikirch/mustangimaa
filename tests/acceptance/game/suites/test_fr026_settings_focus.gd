extends "res://tests/acceptance/game/suites/test_ui_everywhere.gd"
## FR-026 AC-6: a parent who opens the settings with the keyboard or gamepad and presses the same key once too often changes nothing.


func define() -> void:
	test("FR-026 / AC-6 on screen: after the gate is solved by keyboard or gamepad one more press changes nothing; the focus is on what holds already or on Sulge, for every age group", "t_one_more")
	test("FR-026 / AC-6 on screen: the same from the start screen, where only the settings of the computer are shown", "t_from_start")
	test("FR-026 / AC-6: choosing the age group that holds already keeps the math stage", "t_same_age")


func _state() -> Dictionary:
	var m: Dictionary = core.math_progress() if not core.profile().is_empty() else {}
	m.erase("stage_play_time")
	return {"settings": core.settings().duplicate(true), "player": core.profile().duplicate(true), "math": m}


func _changes(before: Dictionary, now: Dictionary) -> Array:
	var out := []
	for part in before:
		for k in before[part]:
			if now[part].get(k) != before[part][k]:
				out.append("%s: %s became %s" % [k, before[part][k], now[part].get(k)])
	return out


func _send_ok(device: String) -> void:
	for down in [true, false]:
		if device == "keyboard":
			key(KEY_ENTER, down)
		else:
			pad(JOY_BUTTON_A, down)


## From the gear to the open settings with one device; the answer is typed. The last press is sent `presses` times without a frame between.
func _solve_gate(device: String, where: String, presses: int) -> bool:
	if not await _choose(device, core.text("parent.title"), where) or not expect_eq(core.screen(), "parent_gate", "%s, %s: the screen after the gear" % [where, device]):
		return false
	var g: Dictionary = core.open_parent_gate()
	var f := field("the parent gate")
	if f == null:
		return false
	if _focus() != f:
		f.grab_focus()
		await step(0.02)
	for c in str(int(g["a"]) * int(g["b"])):
		await press_key(KEY_NONE, c.unicode_at(0))
	if device == "gamepad":
		var ok := _focusable().filter(func(b): return b is BaseButton and name_of(b) == norm(core.text("parent.ok")))
		var way = _way(device, f, ok[0]) if not ok.is_empty() else null
		if not expect(way != null, "%s: the button %s of the gate cannot be reached" % [device, core.text("parent.ok")]):
			return false
		for w in way:
			await _press(device, w)
	for i in presses:
		_send_ok(device)
	await step(0.02)
	return expect_eq(core.screen(), "settings", "%s, %s: the screen after the right answer" % [where, device])


func _holds_already(who: String) -> void:
	var f := _focus()
	var name := name_of(f) if f is BaseButton else str(f)
	expect(f is BaseButton and (name == norm(core.text("common.close")) or f.toggle_mode and f.button_pressed), "%s: the settings open with the focus on \"%s\", which is neither chosen already nor Sulge" % [who, name])


func _try(device: String, where: String, who: String) -> bool:
	for presses in [1, 2]:
		var before := _state()
		if not await _solve_gate(device, where, presses):
			return false
		if presses == 2:
			expect_eq(_changes(before, _state()), [], "%s: a double press on the gate changed" % who)
		for i in 2:
			await step(0.02)
		_holds_already(who)
		_send_ok(device)
		await step(0.02)
		await step(0.02)
		expect_eq(_changes(before, _state()), [], "%s: one more press in the new settings changed" % who)
		if core.screen() == "settings":
			core.close_settings()
		await steps(0.1, 0.05)
		if where == "stall":
			tree().root.gui_release_focus()      # back to walking; elsewhere something always has the focus
		if has_problems():
			return false
	return true


func t_one_more():
	for device in ["keyboard", "gamepad"]:
		for i in AGE_GROUPS.size():
			var age: String = AGE_GROUPS[i]
			var id := await guest("Anu", {"letter_case": ["lower", "cursive", "upper"][i % 3], "read_aloud": i % 2 == 0}, age)
			pass_gate(core)      # one solved task: a new start of the math would be seen
			_to_stall()
			await steps(0.2, 0.05)
			expect(not core.math_progress()["recent"].is_empty(), "no task solved yet")
			if not await _try(device, "stall", "ages %s, %s" % [age, device]):
				return done()
			await remove_guest(id)
	return done()


func t_from_start():
	var id := await guest("Anu")
	core.pause()
	core.pause_select("switch_player")
	await steps(0.1, 0.05)
	for device in ["keyboard", "gamepad"]:
		if not await _try(device, "start", "start screen, %s" % device):
			break
	if core.screen() == "start":
		core.select_profile(id)
		await remove_guest(id)
	else:
		close_game()
	return done()


func t_same_age():
	var id := await guest("Anu", {}, "7-9")
	for i in 40:
		if int(core.math_progress()["stage"]) >= 2:
			break
		pass_gate(core)
		lead(core, "paddock")
		refill(core)
	pass_gate(core)
	expect_eq(core.math_progress()["stage"], 2, "the stage before")
	var before := _state()
	open_settings(core)
	await step(0.05)
	await press_button(core.text("age.7-9"), "settings")
	expect_eq(_changes(before, _state()), [], "pressing 7-9 at age 7-9 changed")
	expect(core.set_setting("age_group", "7-9"), "the age group that holds already is refused")
	expect_eq(_changes(before, _state()), [], "setting 7-9 at age 7-9 changed")
	core.close_settings()
	await remove_guest(id)
	return done()
