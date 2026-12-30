extends "res://tests/acceptance/game/suites/test_ui_tasks.gd"
## FR-036 AC-5 for the pictures of the gate tasks: the things and shapes, the numbers in dots, and what the game draws itself for one
## task (the clock, the strips of a hint).

const Look = preload("res://tests/acceptance/game/look.gd")


func define() -> void:
	test("FR-036 / AC-5 on screen: the pictures of all tasks of ages 3-6 are clear on their card and have no nearly black outline", "t_small_pictures")
	test("FR-036 / AC-5 on screen: the clock and the strips of the hints are clear on the card and have no nearly black outline", "t_drawn_pictures")


func _faults(who: String) -> void:
	for c in pictures():
		var back = Look.behind(c)
		if back == null:
			continue
		var t := own_picture(c)
		var fault := Look.picture_fault(t, back)
		if fault != "":
			_bad["%s on #%s" % [t.resource_path.trim_prefix(ICONS) if t.resource_path != "" else who + ", drawn picture", back.to_html(false)]] = fault


var _bad := {}


func t_small_pictures():
	for age in SMALL:
		var id := await guest("Anu", {}, age)
		for stage in range(1, STAGES[age] + 1):
			if not await _climb(stage):
				return done()
			for i in 4:
				if (await _open()).is_empty():
					return done()
				await _show("ages %s, stage %d" % [age, stage])
				_faults("ages %s, stage %d" % [age, stage])
				solve(core, i % 2 == 0)
		await remove_guest(id)
	await steps(6.0, 0.1)
	expect(_bad.is_empty(), "%d problems: %s" % [_bad.size(), _bad])
	return done()


func t_drawn_pictures():
	_bad = {}
	var drawn := 0
	for at in [["7-9", 5], ["7-9", 6], ["10-12", 2], ["13+", 1]]:
		var id := await guest("Anu", {}, at[0])
		if not await _climb(at[1]):
			return done()
		for help in [false, true]:
			if help:
				await _needs_help()
			for i in 3:
				var t := await _open()
				if t.is_empty():
					return done()
				expect_eq(t["hint"], help, "ages %s, stage %d: a hint" % at)
				await _show("ages %s, stage %d" % at)
				drawn += pictures().filter(func(c): return own_picture(c).resource_path == "" and Look.behind(c) != null).size()
				_faults("ages %s, stage %d, %s" % [at[0], at[1], "hint" if help else "task"])
				solve(core, not help and i % 2 == 0)
		await remove_guest(id)
	await steps(6.0, 0.1)      # the last praise is gone before another player comes
	expect(drawn > 0, "no picture drawn for a task was seen")
	expect(_bad.is_empty(), "%d problems: %s" % [_bad.size(), _bad])
	return done()
