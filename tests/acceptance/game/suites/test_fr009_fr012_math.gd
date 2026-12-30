extends "res://tests/acceptance/game/suite.gd"
## FR-009 gate task, FR-010 tasks per age group, FR-011 adaptive difficulty, FR-012 hints instead of punishment.

const STAGES := {"3-4": 4, "5-6": 4, "7-9": 6, "10-12": 4, "13+": 4}


func define() -> void:
	test("FR-009 / AC-1: the gate shows (and with read-aloud speaks) a task from the profile's current stage", "t_fr009_ac1")
	test("FR-009 / AC-2: a right answer opens the gate with spoken praise and the horse may go on", "t_fr009_ac2")
	test("FR-009 / AC-3: the task has no time limit", "t_fr009_ac3")
	test("FR-009 / AC-4: ages 3-6 pick from three pictures; ages 7+ type the number or pick from four", "t_fr009_ac4")
	test("FR-010 / AC-1: 1000 tasks per stage stay inside the stage and have exactly one right choice", "t_fr010_ac1")
	test("FR-010 / AC-2: two tasks in a row are never exactly the same", "t_fr010_ac2")
	test("FR-010 / AC-3: tasks for ages 3-6 show as many pictures as the numbers and can be solved without reading", "t_fr010_ac3")
	test("FR-010 / AC-4: a new profile's first task is from stage 1 of its age group", "t_fr010_ac4")
	test("FR-011 / AC-1: after 2 hours on a stage with at least half right, the next task is from the next stage", "t_fr011_ac1")
	test("FR-011 / AC-2: 9 of the last 10 right (10+ solved) moves up at once, whatever the time", "t_fr011_ac2")
	test("FR-011 / AC-3: under half right at 2 hours: no move up and a picture hint until half are right again", "t_fr011_ac3")
	test("FR-011 / AC-4: on the last stage the stage stays and tasks mix all stages of the group", "t_fr011_ac4")
	test("FR-011 / AC-5: the stage never goes down by itself", "t_fr011_ac5")
	test("FR-011 / AC-6: stage, time on stage and the last 10 results are saved", "t_fr011_ac6")
	test("FR-012 / AC-1: a first wrong answer takes nothing away, is not called wrong, gives a kind hint and a retry", "t_fr012_ac1")
	test("FR-012 / AC-2: after the third wrong answer the solution is shown step by step and the shown answer opens the gate", "t_fr012_ac2")


# ------------------------------------------------------------------ helpers

func _is_int(v) -> bool:
	return typeof(v) == TYPE_INT or (typeof(v) == TYPE_FLOAT and is_equal_approx(v, roundf(v)))


func _num(v) -> float:
	return float(v) if (typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT) else NAN


func _in(v, lo: float, hi: float) -> bool:
	return _is_int(v) and float(v) >= lo and float(v) <= hi


func _arith(t: Dictionary, ops: Array, lo: float, hi: float) -> String:
	var o: Array = t.get("operands", [])
	if o.size() != 2:
		return "arith needs two operands"
	if not ops.has(t.get("op", "")):
		return "op %s not in %s" % [t.get("op"), str(ops)]
	var a := _num(o[0])
	var b := _num(o[1])
	var expected := NAN
	match t["op"]:
		"+": expected = a + b
		"-": expected = a - b
		"*": expected = a * b
		"/": expected = a / b if b != 0.0 else NAN
	if not is_equal_approx(_num(t.get("answer")), expected):
		return "answer %s != %s %s %s" % [t.get("answer"), a, t["op"], b]
	if not (_in(o[0], lo, hi) and _in(o[1], lo, hi) and _in(t["answer"], lo, hi)):
		return "values outside %s-%s" % [lo, hi]
	return ""


## "" when the task belongs to the stage, else a reason.
func validate(t: Dictionary, g: String, s: int) -> String:
	if t.get("age_group", "") != g or int(t.get("stage", -1)) != s:
		return "task says %s/%s" % [t.get("age_group"), t.get("stage")]
	var k: String = t.get("kind", "")
	var o: Array = t.get("operands", [])
	var ans = t.get("answer")
	var key := "%s/%d" % [g, s]
	match key:
		"3-4/1", "3-4/2":
			var hi := 3.0 if s == 1 else 5.0
			if k != "count" or not _in(ans, 1, hi):
				return "count 1-%s expected, got %s %s" % [hi, k, ans]
		"3-4/3":
			if k != "compare" or o.size() != 2 or not _in(o[0], 1, 5) or not _in(o[1], 1, 5) or _num(o[0]) == _num(o[1]):
				return "compare of two different numbers 1-5 expected"
			if _num(ans) != maxf(_num(o[0]), _num(o[1])):
				return "compare answer must be the larger group"
		"3-4/4":
			if k != "shape" or typeof(ans) != TYPE_STRING or ans == "":
				return "shape task expected"
		"5-6/1":
			if k != "arith":
				return "arith expected"
			var e := _arith(t, ["+"], 0, 5)
			if e != "":
				return e
		"5-6/2":
			if k != "arith":
				return "arith expected"
			var e52 := _arith(t, ["+", "-"], 0, 5)
			if e52 != "":
				return e52
		"5-6/3":
			if k != "arith":
				return "arith expected"
			var e53 := _arith(t, ["+", "-"], 0, 10)
			if e53 != "":
				return e53
		"5-6/4":
			if k != "count" or not _in(ans, 1, 20):
				return "count 1-20 expected"
		"7-9/1":
			if k != "arith":
				return "arith expected"
			var e71 := _arith(t, ["+", "-"], 0, 20)
			if e71 != "":
				return e71
		"7-9/2":
			if k != "arith":
				return "arith expected"
			var e72 := _arith(t, ["+", "-"], 0, 100)
			if e72 != "":
				return e72
		"7-9/3":
			if k != "arith":
				return "arith expected"
			var e3 := _arith(t, ["*"], 0, 100)
			if e3 != "":
				return e3
			if not ([2.0, 5.0, 10.0].has(_num(o[0])) or [2.0, 5.0, 10.0].has(_num(o[1]))):
				return "one factor must be 2, 5 or 10"
			if _num(o[0]) > 10 or _num(o[1]) > 10:
				return "factors up to 10"
		"7-9/4":
			if k != "arith":
				return "arith expected"
			var e4 := _arith(t, ["*"], 0, 100)
			if e4 != "":
				return e4
			if _num(o[0]) > 10 or _num(o[1]) > 10:
				return "factors up to 10"
		"7-9/5":
			if k != "money" or not _is_int(ans) or _num(ans) < 0:
				return "money task with whole cents expected"
		"7-9/6":
			if k != "clock" or not (ans is Dictionary):
				return "clock task expected"
			if not _in(ans.get("h"), 1, 12) or not [0.0, 15.0, 30.0, 45.0].has(_num(ans.get("m"))):
				return "clock answer must be a full, half or quarter hour"
		"10-12/1":
			if k != "arith":
				return "arith expected"
			var e5 := _arith(t, ["*", "/"], 0, 100)
			if e5 != "":
				return e5
			if t["op"] == "/" and _num(o[1]) == 0:
				return "division by zero"
		"10-12/2":
			if k != "fraction" or o.size() != 2 or not [2.0, 3.0, 4.0].has(_num(o[0])):
				return "fraction with half, third or quarter expected"
			if fmod(_num(o[1]), _num(o[0])) != 0.0 or _num(ans) != _num(o[1]) / _num(o[0]):
				return "fraction answer must be a whole part of the quantity"
		"10-12/3":
			if k != "percent" or o.size() < 2 or not [10.0, 20.0, 25.0, 50.0].has(_num(o[0])):
				return "percent 10/20/25/50 expected"
			var part := _num(o[1]) * _num(o[0]) / 100.0
			if not (is_equal_approx(_num(ans), part) or is_equal_approx(_num(ans), _num(o[1]) - part)):
				return "percent answer must be the part or the discounted price"
		"10-12/4":
			if k != "units" or o.size() != 3:
				return "units task expected"
			var f := {"cm>m": 0.01, "m>cm": 100.0, "g>kg": 0.001, "kg>g": 1000.0, "min>h": 1.0 / 60.0, "h>min": 60.0}
			var pair := "%s>%s" % [o[1], o[2]]
			if not f.has(pair):
				return "unit pair %s not allowed" % pair
			if not is_equal_approx(_num(ans), _num(o[0]) * f[pair]):
				return "unit conversion wrong"
		"13+/1":
			if k != "percent" or o.size() < 2:
				return "percent expected"
			var part2 := _num(o[1]) * _num(o[0]) / 100.0
			if not (is_equal_approx(_num(ans), part2) or is_equal_approx(_num(ans), _num(o[1]) - part2) or is_equal_approx(_num(ans), _num(o[1]) + part2)):
				return "percent answer inconsistent"
		"13+/2":
			if k != "profit" or o.size() != 3 or not is_equal_approx(_num(ans), _num(o[0]) - _num(o[1]) - _num(o[2])):
				return "profit = sale - purchase - costs expected"
		"13+/3":
			if k != "budget" or o.size() != 2 or _num(o[1]) <= 0 or _num(ans) != floorf(_num(o[0]) / _num(o[1])):
				return "budget = how many items the money buys expected"
		"13+/4":
			if k != "equation" or o.size() != 2 or not _is_int(ans):
				return "equation with an integer answer expected"
			if t.get("op", "") == "x+a=b":
				if _num(ans) + _num(o[0]) != _num(o[1]):
					return "x + a = b not satisfied"
			elif t.get("op", "") == "a*x=b":
				if _num(o[0]) * _num(ans) != _num(o[1]):
					return "a * x = b not satisfied"
			else:
				return "equation form must be x+a=b or a*x=b"
		_:
			return "unknown stage " + key
	var ch: Array = t.get("choices", [])
	var right := 0
	for c in ch:
		if c == ans:
			right += 1
	if right != 1:
		return "%d choices equal the answer (must be exactly 1)" % right
	return ""


func signature(t: Dictionary) -> String:
	var c := t.duplicate(true)
	c.erase("id")
	c.erase("hint")
	return var_to_str(c)


func _answers(core, pattern: Array, dest := "arena") -> Array:
	var tasks := []
	for ok in pattern:
		tasks.append(pass_gate(core, dest, ok))
	return tasks


func _next_task(core) -> Dictionary:
	var t := open_gate(core, "arena")
	return t


# ------------------------------------------------------------------ FR-009

func t_fr009_ac1():
	var core = boot(new_env())
	new_game(core, "Mari", "5-6")
	expect_eq(core.profile()["read_aloud"], true, "read-aloud on for 5-6")
	var t := open_gate(core, "arena")
	expect_eq(int(t.get("stage", -1)), int(core.math_progress()["stage"]), "task stage = profile stage")
	expect_eq(t.get("age_group", ""), "5-6", "task age group")
	var said := events_of(core.drain_events(), "say")
	expect(said.size() > 0, "the task was not read aloud")
	for k in t.get("speech", []):
		expect_text_key(k, "task speech")
	return done()


func t_fr009_ac2():
	var core = boot(new_env())
	new_game(core, "Jaan", "7-9")
	var t := open_gate(core, "arena")
	core.drain_events()
	var r: Dictionary = core.answer_choice(correct_index(t))
	expect(bool(r.get("correct", false)), "right answer not accepted")
	expect(bool(r.get("gate_open", false)), "gate did not open")
	var praise := events_of(core.drain_events(), "praise")
	expect(praise.size() > 0, "no spoken praise")
	for i in 60:
		if core.location() == "arena":
			break
		core.advance(1.0)
	expect_eq(core.location(), "arena", "the horse could not go on")
	return done()


func t_fr009_ac3():
	var core = boot(new_env())
	new_game(core, "Jaan", "7-9")
	var t := open_gate(core, "arena")
	run(core, 3600.0)
	expect_eq(core.screen(), "gate", "task closed after an hour without an answer")
	expect_eq(signature(core.current_task()), signature(t), "task changed while waiting")
	expect(bool(core.answer_choice(correct_index(t)).get("correct", false)), "answering after an hour")
	return done()


func t_fr009_ac4():
	for g in SMALL:
		var core = boot(new_env())
		new_game(core, "Mari", g)
		var t := open_gate(core, "arena")
		expect_eq(t.get("input_mode", ""), "choice3", "input mode for " + g)
		expect_eq(t.get("choices", []).size(), 3, "choices for " + g)
		var pics: Array = t.get("choice_pictures", [])
		expect_eq(pics.size(), 3, "picture choices for " + g)
		for p in pics:
			expect(p != null and str(p) != "", "empty picture choice")
	for g in OLDER:
		var core2 = boot(new_env())
		new_game(core2, "Jaan", g)
		var t2 := open_gate(core2, "arena")
		expect_eq(t2.get("input_mode", ""), "type_or_choice4", "input mode for " + g)
		expect_eq(t2.get("choices", []).size(), 4, "choices for " + g)
		if _is_int(t2.get("answer")):
			var r: Dictionary = core2.answer_typed(str(int(t2["answer"])))
			expect(bool(r.get("correct", false)), "typed answer not accepted for " + g)
		else:
			fail("stage 1 of %s must have a whole-number answer" % g)
	return done()


# ------------------------------------------------------------------ FR-010

func t_fr010_ac1():
	var core = boot(new_env())
	for g in AGE_GROUPS:
		expect_eq(core.stage_count(g), STAGES[g], "stage count for " + g)
		for s in range(1, STAGES[g] + 1):
			expect_text_key(core.stage_name_key(g, s), "stage name %s/%d" % [g, s])
			for i in 1000:
				var t: Dictionary = core.generate_task(g, s)
				var why := validate(t, g, s)
				if why != "":
					fail("%s stage %d task %d: %s -- %s" % [g, s, i, why, str(t)])
					break
	return done()


func t_fr010_ac2():
	var core = boot(new_env())
	for g in AGE_GROUPS:
		for s in range(1, STAGES[g] + 1):
			var prev := signature(core.generate_task(g, s))
			for i in 200:
				var cur := signature(core.generate_task(g, s))
				if cur == prev:
					fail("%s stage %d: two identical tasks in a row: %s" % [g, s, cur])
					break
				prev = cur
	return done()


func t_fr010_ac3():
	var core = boot(new_env())
	var t_all := texts()
	for g in SMALL:
		for s in range(1, STAGES[g] + 1):
			for i in 200:
				var t: Dictionary = core.generate_task(g, s)
				var groups: Array = t.get("item_groups", [])
				var k: String = t.get("kind", "")
				var bad := ""
				if k == "count":
					if groups != [t["answer"]] and not (groups.size() == 1 and _num(groups[0]) == _num(t["answer"])):
						bad = "count task needs one picture group equal to the answer"
				elif k == "compare" or k == "arith":
					var o: Array = t.get("operands", [])
					if groups.size() != o.size():
						bad = "one picture group per number"
					else:
						for j in o.size():
							if _num(groups[j]) != _num(o[j]):
								bad = "picture count differs from the number"
				var pics: Array = t.get("choice_pictures", [])
				if pics.size() != t.get("choices", []).size():
					bad = "every choice needs a picture"
				var speech: Array = t.get("speech", [])
				if speech.is_empty():
					bad = "the task must be spoken"
				for key in speech:
					if not t_all.has(key) or voice_file(key) == "":
						bad = "speech key %s has no text or voice file" % key
				if bad != "":
					fail("%s stage %d: %s -- %s" % [g, s, bad, str(t)])
					break
	return done()


func t_fr010_ac4():
	for g in AGE_GROUPS:
		var core = boot(new_env())
		new_game(core, "Mari", g)
		var t := open_gate(core, "arena")
		expect_eq(int(t.get("stage", -1)), 1, "first task stage for " + g)
		expect_eq(t.get("age_group", ""), g, "first task age group")
	return done()


# ------------------------------------------------------------------ FR-011

func t_fr011_ac1():
	var core = boot(new_env())
	new_game(core, "Jaan", "7-9")
	_answers(core, [true, false, true, false, true, false, true, false, true, false])
	var p := float(core.math_progress()["stage_play_time"])
	expect(p < 7200.0 - 600.0, "too much time already on the stage: %s" % p)
	lead(core, "paddock")
	run(core, 7200.0 - float(core.math_progress()["stage_play_time"]) - 300.0)
	var before := pass_gate(core, "arena", true)
	expect_eq(int(before["stage"]), 1, "stage before 2 hours")
	run(core, 600.0)
	var after := _next_task(core)
	expect_eq(int(after["stage"]), 2, "stage after 2 hours with at least half right")
	return done()


func t_fr011_ac2():
	var core = boot(new_env())
	new_game(core, "Jaan", "7-9")
	_answers(core, [false, true, true, true, true, true, true, true, true])
	var tenth := pass_gate(core, "arena", true)
	expect_eq(int(tenth["stage"]), 1, "the 10th task is still stage 1 (fewer than 10 solved)")
	var next := _next_task(core)
	expect_eq(int(next["stage"]), 2, "9 of the last 10 right must move up at once")
	return done()


func t_fr011_ac3():
	var core = boot(new_env())
	new_game(core, "Jaan", "7-9")
	_answers(core, [false, false, false, false, false, false, true, true, true, true])
	lead(core, "paddock")
	run(core, 7200.0 - float(core.math_progress()["stage_play_time"]) + 120.0)
	var t1 := open_gate(core, "arena")
	expect_eq(int(t1["stage"]), 1, "no move up with under half right")
	expect_eq(t1.get("hint", false), true, "picture hint missing with under half right")
	solve(core, false)
	var t2 := _next_task(core)
	expect_eq(int(t2["stage"]), 1, "still no move up")
	expect_eq(t2.get("hint", false), true, "hint must stay until half are right")
	solve(core, true)
	var t3 := _next_task(core)
	expect_eq(t3.get("hint", true), false, "hint must go once half of the last 10 are right")
	return done()


func t_fr011_ac4():
	var core = boot(new_env())
	new_game(core, "Mari", "3-4")
	for i in 40:
		pass_gate(core, "arena", true)
		refill(core)
	expect_eq(int(core.math_progress()["stage"]), 4, "reached the last stage of 3-4")
	var stages := {}
	for i in 40:
		var t := pass_gate(core, "arena", true)
		stages[int(t["stage"])] = true
		refill(core)
	expect_eq(int(core.math_progress()["stage"]), 4, "stage stays on the last one")
	expect(stages.size() >= 3, "tasks on the last stage must mix the group's stages, got %s" % str(stages.keys()))
	return done()


func t_fr011_ac5():
	var core = boot(new_env())
	new_game(core, "Jaan", "7-9")
	for i in 10:
		pass_gate(core, "arena", true)
	for i in 20:
		var t := pass_gate(core, "arena", false)
		if i == 0:
			expect_eq(int(t["stage"]), 2, "moved up to stage 2 after 10 right")
		refill(core)
	lead(core, "paddock")
	run(core, 3 * 3600.0)
	expect(int(core.math_progress()["stage"]) >= 2, "stage went down")
	expect(int(_next_task(core)["stage"]) >= 2, "a task from a lower stage")
	return done()


func t_fr011_ac6():
	var env := new_env()
	var core = boot(env)
	var id := new_game(core, "Jaan", "7-9")
	for i in 10:
		pass_gate(core, "arena", true)
	_answers(core, [true, false, true])
	var before: Dictionary = core.math_progress()
	expect_eq(int(before["stage"]), 2, "stage before quitting")
	core = restart(core, env)
	core.select_profile(id)
	var after: Dictionary = core.math_progress()
	expect_eq(int(after["stage"]), 2, "stage after resuming")
	expect_near(after["stage_play_time"], float(before["stage_play_time"]), 1.0, "time on stage after resuming")
	expect_eq(after["recent"], before["recent"], "last 10 results after resuming")
	expect_eq(int(after["solved"]), int(before["solved"]), "solved count after resuming")
	return done()


# ------------------------------------------------------------------ FR-012

func _snapshot(core) -> String:
	return var_to_str([core.bars(), core.horses(), core.awards(), core.horse_status()])


func t_fr012_ac1():
	var core = boot(new_env())
	new_game(core, "Mari", "5-6")
	var t := open_gate(core, "arena")
	core.drain_events()
	var before := _snapshot(core)
	var r: Dictionary = core.answer_choice(wrong_index(t))
	expect_eq(r.get("correct", true), false, "wrong answer reported as right")
	expect_eq(r.get("retry", false), true, "no new try after a wrong answer")
	expect_text_key(r.get("hint_key", ""), "hint after a wrong answer")
	var hint: String = texts().get(r.get("hint_key", ""), "").to_lower()
	expect(hint.find("vale") == -1, "the hint must not say 'vale': " + hint)
	expect_eq(_snapshot(core), before, "bars, horses or awards changed after a wrong answer")
	var said := events_of(core.drain_events(), "say").map(func(e): return e.get("key", ""))
	expect(said.has(r.get("hint_key", "")), "hint not read aloud with read-aloud on")
	expect_eq(core.screen(), "gate", "the task stays open")
	expect(bool(core.answer_choice(correct_index(t)).get("correct", false)), "second try not accepted")
	return done()


func t_fr012_ac2():
	for g in ["3-4", "10-12"]:
		var core = boot(new_env())
		new_game(core, "Mari", g)
		var t := open_gate(core, "arena")
		core.answer_choice(wrong_index(t))
		core.answer_choice(wrong_index(t))
		core.drain_events()
		var r: Dictionary = core.answer_choice(wrong_index(t))
		expect_eq(r.get("show_solution", false), true, "no solution after the third wrong answer (%s)" % g)
		var steps: Array = r.get("solution_steps", [])
		expect(steps.size() >= 1, "solution has no steps (%s)" % g)
		for s in steps:
			if typeof(s) == TYPE_STRING and texts().has(s):
				expect_text_key(s, "solution step")
		if g == "3-4":
			expect(events_of(core.drain_events(), "say").size() > 0, "small children's solution is read aloud")
		expect_eq(core.screen(), "gate", "gate stays until the shown answer is chosen")
		var r2: Dictionary = core.answer_choice(correct_index(t))
		expect_eq(r2.get("gate_open", false), true, "the shown answer must open the gate (%s)" % g)
	return done()
