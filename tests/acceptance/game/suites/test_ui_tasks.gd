extends "res://tests/acceptance/game/ui_suite.gd"
## The gate tasks on the screen for all 22 stages of the five age groups (approval of iteration 7, item 4): the task, its
## pictures and answers (FR-009, FR-010), the hint in pictures (FR-011 AC-3), the solution (FR-012) and the names of the
## answers (FR-019 AC-2). Every stage is reached by playing: ten right answers for each stage before it.

const STAGES := {"3-4": 4, "5-6": 4, "7-9": 6, "10-12": 4, "13+": 4}
const UNIT_FACTOR := {"cm": 100, "m": 100, "g": 1000, "kg": 1000, "min": 60, "h": 60}


func define() -> void:
	test("FR-009 / AC-1, AC-4 and FR-010 / AC-3 on screen: all 8 stages of ages 3-6 show the things to count or the shape to find, and three answers in pictures", "t_small_stages")
	test("FR-009 / AC-1, AC-4 on screen: all 14 stages of ages 7+ show every number of the task and four answers, and take the typed answer", "t_big_stages")
	test("FR-010 on screen, ages 7-9 stage 6: the clock has 12 numbers and two hands that show the time asked", "t_clock")
	test("FR-011 / AC-3 on screen: every one of the 22 stages gets a hint in pictures at once, also shapes and full hours", "t_hints")
	test("FR-012 / AC-1, AC-2 on screen: at all 22 stages a wrong answer gets a hint, the third one the solution step by step with all its numbers, nothing red", "t_solutions")
	test("FR-012 / AC-2 on screen: for ages 3-6 the things in the picture are counted aloud together in the solution", "t_counted_aloud")
	test("FR-019 / AC-2 on screen: with read-aloud on the answers of all 22 stages say their name on focus", "t_answer_names")


# ---------------------------------------------------------------- getting to a stage

var _looked := true


func _open() -> Dictionary:
	if _looked:
		await step(0.02)      # the screen sees that the last gate is behind the player
	_looked = false
	if core.location() != "paddock":
		lead(core, "paddock")
	refill(core)
	core.lead_horse_to("arena")
	return core.current_task() if expect_eq(core.screen(), "gate", "the gate task") else {}


## Plays up to a stage; the next gate is of that stage.
func _climb(stage: int) -> bool:
	for i in 80:
		if int(core.math_progress()["stage"]) >= stage:
			break
		if (await _open()).is_empty():
			return false
		# The task that opened may already be the first one of the next stage.
		solve(core)
	return expect_eq(core.math_progress()["stage"], stage, "the stage reached")


## A player at a stage who needs help: ten wrong first answers and more than two hours on the stage.
func _needs_help() -> void:
	for i in 10:
		if (await _open()).is_empty():
			return
		solve(core, false)
	for i in 13:
		core.advance(600.0)      # over two hours of waiting for each of 22 stages


func _show(who: String) -> void:
	_looked = true
	core.skip_explanation()
	await steps(0.1, 0.05)
	expect(reads(core.text("gate.title")), "%s: the gate is not on the screen" % who)


## What tells one task of a stage from another: the operation, the units, the quarter of the hour.
func _sort(t: Dictionary) -> String:
	match t["kind"]:
		"clock":
			return str(t["answer"]["m"])
		"units":
			return "%s %s" % [t["operands"][1], t["operands"][2]]
		"money":
			return "%s %s" % [int(t["operands"][1]) >= 100, int(t["operands"][1]) % 100 > 0]
	return t["op"]


## Texts of the panel that are not on a button.
func _panel_texts() -> Array:
	return texts_shown().filter(func(t):
		var n: Node = t["control"]
		if not ui.menu_panel().is_ancestor_of(n):
			return false
		while n != ui.menu_panel():
			if n is BaseButton:
				return false
			n = n.get_parent()
		return true).map(func(t): return t["text"])


## The numbers in some texts, for example ["12", "2,30", "3:15"].
func _numbers(texts_: Array) -> Array:
	var out := []
	for m in RegEx.create_from_string("\\d+(?:[.,:]\\d+)*").search_all(" ".join(PackedStringArray(texts_))):
		out.append(m.get_string().trim_suffix(",").trim_suffix("."))
	return out


func _has_amount(numbers: Array, cents: int) -> bool:
	if numbers.has(str(cents)) or numbers.has("%d,%02d" % [cents / 100, cents % 100]):
		return true
	return (cents < 100 or numbers.has(str(cents / 100))) and (cents % 100 == 0 or numbers.has(str(cents % 100)))


## The numbers of the task that are missing in some texts.
func _missing(t: Dictionary, numbers: Array) -> Array:
	var o: Array = t["operands"]
	match t["kind"]:
		"clock", "shape":
			return []
		"money":
			return o.filter(func(c): return not _has_amount(numbers, int(c)))
		"fraction":
			return [] if numbers.has(str(o[1])) else [o[1]]
	return o.filter(func(x): return (x is int or x is float) and not numbers.has(str(int(x))))


# ---------------------------------------------------------------- the tasks

func t_small_stages():
	for age in SMALL:
		var id := await guest("Anu", {}, age)
		for stage in range(1, STAGES[age] + 1):
			if not await _climb(stage):
				return done()
			var seen := {}
			for i in 6:
				var t := await _open()
				if t.is_empty():
					return done()
				if not seen.has(_sort(t)):
					seen[_sort(t)] = true
					await _show("ages %s, stage %d" % [age, stage])
					_look_small(t, "ages %s, stage %d" % [age, stage])
				solve(core, i % 2 == 0)
			if stage == 2 and age == "5-6":
				expect(seen.size() == 2, "both plus and minus are expected at stage 2, seen %s" % [seen.keys()])
		await remove_guest(id)
		if has_problems():
			break
	return done()


func _look_small(t: Dictionary, who: String) -> void:
	if t["kind"] == "shape":
		var path := ""
		for i in t["choices"].size():
			if t["choices"][i] == t["answer"]:
				path = t["choice_pictures"][i]
		var big := _task_pictures().filter(func(c): return own_picture(c).resource_path == path and c.size.x >= 64.0 and c.size.y >= 64.0)
		expect(big.size() == 1, "%s: the shape to find (%s) is shown %d times beside the answers" % [who, t["answer"], big.size()])
	else:
		var wanted := 0
		for n in t["item_groups"]:
			wanted += int(n)
		expect_eq(pictures("%sitems/%s.svg" % [ICONS, t["item"]]).size(), wanted, "%s: things to count for %s" % [who, t["operands"]])
	if t["kind"] == "arith":
		expect(_panel_texts().any(func(s): return s.contains("+" if t["op"] == "+" else "−") or t["op"] == "-" and s.contains("-")), "%s: the sign %s is not shown" % [who, t["op"]])
	expect_eq(t["choice_pictures"].size(), 3, "%s: answers in pictures" % who)
	for i in 3:
		var b := _answer_button(t, i)
		if b != null:
			expect(b.size.x >= 48.0 and b.size.y >= 48.0, "%s: an answer is only %s pixels" % [who, b.size])
	expect(controls("LineEdit").is_empty(), "%s: small players are asked to write" % who)


func t_big_stages():
	for age in OLDER:
		var id := await guest("Anu", {}, age)
		for stage in range(1, STAGES[age] + 1):
			if not await _climb(stage):
				return done()
			var seen := {}
			for i in 40:
				var t := await _open()
				if t.is_empty():
					return done()
				var who := "ages %s, stage %d" % [age, stage]
				if seen.has(_sort(t)):
					solve(core, i % 2 == 0)
					continue
				seen[_sort(t)] = true
				await _show(who)
				if t["kind"] == "clock":
					expect(not _faces().is_empty(), "%s: there is no clock" % who)
				var lacks := _missing(t, _numbers(_panel_texts()))
				if not lacks.is_empty():
					fail("%s: %s of the task %s cannot be read on the gate, which shows %s" % [who, lacks, t["operands"], _panel_texts()])
				expect_eq(range(t["choices"].size()).filter(func(k): return _answer_button(t, k) != null).size(), 4, "%s: answers to choose from" % who)
				if i % 2 == 1:
					core.answer_choice(wrong_index(t))
				var f := field(who)
				if f == null:
					return done()
				await write_in(f, answer_text(t["answer"]))
				await press_key(KEY_ENTER)
				if not expect(core.screen() == "farm" and core.location() == "arena", "%s: typing %s does not open the gate" % [who, answer_text(t["answer"])]):
					solve(core)
		await remove_guest(id)
	return done()


# ---------------------------------------------------------------- the clock

## Big pictures drawn for this task (not files): the clock.
func _faces() -> Array:
	return _task_pictures().filter(func(c): return own_picture(c).resource_path == "" and c.size.x >= 120.0 and absf(c.size.x - c.size.y) < 2.0)


## The hours that stand on the clock where they belong.
func _hours_at(box: Rect2) -> Array:
	var out := []
	for t in texts_shown():
		var at: Vector2 = t["control"].get_global_rect().get_center()
		if box.has_point(at) and t["text"].is_valid_int():
			var degrees := rad_to_deg(Vector2.UP.angle_to(at - box.get_center()))
			if absf(wrapf(degrees - int(t["text"]) * 30.0, -180.0, 180.0)) < 12.0:
				out.append(int(t["text"]))
	out.sort()
	return out


## How much of a line from the middle is ink, at a place of the 12 hours; from and to: parts of the way to the edge.
func _ink(img: Image, hours: float, from: float, to: float) -> float:
	var mid := Vector2(img.get_size()) / 2.0
	var dir := Vector2.UP.rotated(hours / 12.0 * TAU)
	var dark := 0
	for i in 10:
		var p := mid + dir * mid.x * lerpf(from, to, i / 9.0)
		dark += int(img.get_pixelv(Vector2i(p)).get_luminance() < 0.6)
	return dark / 10.0


func t_clock():
	var id := await guest("Anu", {}, "7-9")
	if not await _climb(6):
		return done()
	var drawn := {}
	for i in 60:
		var t := await _open()
		if t.is_empty():
			return done()
		var at: Dictionary = t["answer"]
		if drawn.size() < 8 and not drawn.has(answer_text(at)):
			await _show("the clock")
			var face := _faces()
			if not expect(face.size() == 1, "%d clocks are shown" % face.size()):
				return done()
			expect_eq(_hours_at(face[0].get_global_rect()), range(1, 13), "numbers at their places on the clock")
			var img: Image = own_picture(face[0]).get_image()
			drawn[answer_text(at)] = img.get_data()
			var short_hand := float(at["h"]) + float(at["m"]) / 60.0
			var long_hand := float(at["m"]) / 5.0
			expect(_ink(img, short_hand, 0.12, 0.28) >= 0.9, "%s: no hand points to the hour" % answer_text(at))
			expect(_ink(img, long_hand, 0.12, 0.50) >= 0.9, "%s: no hand points to the minutes" % answer_text(at))
			for other in [1.5, 4.5, 7.5, 10.5]:
				if absf(wrapf(other - short_hand, -6.0, 6.0)) > 1.0 and absf(wrapf(other - long_hand, -6.0, 6.0)) > 1.0:
					expect(_ink(img, other, 0.15, 0.50) == 0.0, "%s: something also points to half past %d" % [answer_text(at), int(other)])
		solve(core, i % 2 == 0)
	if expect(drawn.size() == 8, "only %d different times came in 60 tasks" % drawn.size()):
		for a in drawn:
			for b in drawn:
				expect(a == b or drawn[a] != drawn[b], "the clock looks the same at %s and at %s" % [a, b])
	await remove_guest(id)
	return done()


# ---------------------------------------------------------------- hints

func t_hints():
	for age in AGE_GROUPS:
		var id := await guest("Anu", {}, age)
		for stage in range(1, STAGES[age] + 1):
			if not await _climb(stage):
				return done()
			var who := "ages %s, stage %d" % [age, stage]
			# First without a hint: how many pictures the task has anyway, and the clock for every quarter of the hour.
			var plain := {}
			for i in 80:
				var t := await _open()
				if t.is_empty():
					return done()
				expect(not t["hint"], "%s: a hint for somebody who needs none" % who)
				if not plain.has(_sort(t)):
					await _show(who)
					plain[_sort(t)] = {"task": t, "extra": _extra(t).size(), "face": _face_data()}
				solve(core, i % 2 == 0)
				if i >= 7 and (t["kind"] != "clock" or plain.size() == 4):
					break
			await _needs_help()
			var left := plain.keys()
			for i in 600:
				var t := await _open()
				if t.is_empty():
					return done()
				if not expect(t["hint"], "%s: no hint after 2 hours and ten wrong first answers" % who):
					break
				var s := _sort(t)
				# A clock is compared with the same time without the hint.
				if left.has(s) and (t["kind"] != "clock" or t["answer"] == plain[s]["task"]["answer"]):
					left.erase(s)
					await _show(who)
					var more := _extra(t).size() > int(plain[s]["extra"])
					if t["kind"] == "clock":
						more = more or _face_data() != plain[s]["face"]
					expect(more, "%s: the task %s has a hint, but it shows no more pictures than without; the screen says %s" % [
						who, answer_text(t["answer"]) if t["kind"] == "clock" else t["operands"], _panel_texts()])
				solve(core, false)
				if left.is_empty() or t["kind"] != "clock" and i >= 12:
					break
			expect(left.size() < plain.size(), "%s: no task with a hint was looked at" % who)
			if plain.values()[0]["task"]["kind"] == "clock":
				expect(left.is_empty(), "%s: these quarters were not looked at: %s" % [who, left])
		await remove_guest(id)
	return done()


## Pictures beside the answers that are not the things to count.
func _extra(t: Dictionary) -> Array:
	var item := "%sitems/%s.svg" % [ICONS, t["item"]]
	return _task_pictures().filter(func(c): return own_picture(c).resource_path != item)


func _face_data() -> PackedByteArray:
	return own_picture(_faces()[0]).get_image().get_data() if not _faces().is_empty() else PackedByteArray()


# ---------------------------------------------------------------- the solution

func t_solutions():
	for age in AGE_GROUPS:
		var id := await guest("Anu", {}, age)
		for stage in range(1, STAGES[age] + 1):
			if not await _climb(stage):
				return done()
			var who := "ages %s, stage %d" % [age, stage]
			var seen := {}
			for k in 12:
				var t := await _open()
				if t.is_empty():
					return done()
				if seen.has(_sort(t)):
					solve(core, k % 2 == 0)
					continue
				seen[_sort(t)] = true
				await _show(who)
				var before := []
				for i in 3:
					before = _panel_texts()
					var b := _answer_button(t, wrong_index(t))
					if b == null:
						return done()
					await click(b)
					if i < 2:
						await see(core.text("hint.%d" % (i + 1)), "%s, wrong answer %d" % [who, i + 1])
					not_red("%s, after wrong answer %d" % [who, i + 1])
				_look_solution(t, _panel_texts().filter(func(s): return not before.has(s)), who)
				var right := _answer_button(t, correct_index(t))
				if right != null:
					await click(right)
				if not expect(core.screen() == "farm" and core.location() == "arena", "%s: the answer shown does not open the gate" % who):
					solve(core)
		await remove_guest(id)
	return done()


## shown: the texts that came with the solution. It has to be a calculation, not only its result.
func _look_solution(t: Dictionary, shown: Array, who: String) -> void:
	var numbers := _numbers(shown)
	match t["kind"]:
		"shape":
			expect(shown.any(func(s): return s.contains(core.text("shape." + t["answer"]))), "%s: the solution does not name the shape, new on the screen is %s" % [who, shown])
			return
		"clock":
			expect(numbers.has(answer_text(t["answer"])), "%s: the solution does not show the time %s as on the answers, new on the screen is %s" % [who, answer_text(t["answer"]), shown])
			return
	var lacks := _missing(t, numbers)
	if t["kind"] == "units" and not numbers.has(str(UNIT_FACTOR[t["operands"][1]])):
		lacks.append(UNIT_FACTOR[t["operands"][1]])
	if t["kind"] == "fraction" and not numbers.has(str(t["operands"][0])):
		lacks.append(t["operands"][0])
	if not (_has_amount(numbers, int(t["answer"])) if t["kind"] == "money" else numbers.has(str(int(t["answer"])))):
		lacks.append(t["answer"])
	expect(lacks.is_empty(), "%s: the solution of the %s task %s = %s is not step by step, %s missing; new on the screen is %s" % [who, t["kind"], t["operands"], t["answer"], lacks, shown])


func t_counted_aloud():
	for age in SMALL:
		var id := await guest("Anu", {"read_aloud": true}, age)
		for stage in range(1, STAGES[age] + 1):
			if not await _climb(stage):
				return done()
			var t := await _open()
			if t.is_empty():
				return done()
			await _show("counting")
			for i in 3:
				core.answer_choice(wrong_index(t))
			var said := await listen(60.0)
			var who := "ages %s, stage %d: %s of %s" % [age, stage, t["kind"], t["operands"]]
			match t["kind"]:
				"count":
					var all := range(1, int(t["answer"]) + 1).map(func(n): return "num.%d" % n)
					expect(_in_order(said, all), "%s: 1 to %d is not counted aloud, heard is %s" % [who, t["answer"], said])
				"compare":
					expect(t["operands"].all(func(n): return _in_order(said, range(1, int(n) + 1).map(func(k): return "num.%d" % k))), "%s: both groups are not counted aloud, heard is %s" % [who, said])
				"arith":
					expect(_in_order(said, ["num.%d" % t["operands"][0], "num.%d" % t["operands"][1], "num.%d" % t["answer"]]), "%s: the solution is not read, heard is %s" % [who, said])
				_:
					expect(said.has("shape." + t["answer"]), "%s: the shape is not named, heard is %s" % [who, said])
			solve(core)
		await remove_guest(id)
	return done()


func _in_order(said: Array, wanted: Array) -> bool:
	var at := 0
	for k in said:
		if at < wanted.size() and k == wanted[at]:
			at += 1
		# The same number twice in a row (2 + 2) is heard as one entry when no other word is between.
		while at < wanted.size() and at > 0 and wanted[at] == wanted[at - 1] and k == wanted[at]:
			at += 1
	return at >= wanted.size()


# ---------------------------------------------------------------- names of the answers

func t_answer_names():
	for age in AGE_GROUPS:
		var id := await guest("Anu", {"read_aloud": true}, age)
		for stage in range(1, STAGES[age] + 1):
			if not await _climb(stage):
				return done()
			var seen := {}
			for k in 12:
				var t := await _open()
				if t.is_empty():
					return done()
				if seen.has(_sort(t)):
					solve(core, k % 2 == 0)
					continue
				seen[_sort(t)] = true
				await _show("names")
				var names := {}
				for i in t["choices"].size():
					var b := _answer_button(t, i)
					if b == null:
						return done()
					await hush()
					tree().root.gui_release_focus()
					b.grab_focus()
					var said := await listen(8.0, 0.2)
					var v = t["choices"][i]
					var who := "ages %s, stage %d: the answer %s" % [age, stage, answer_text(v)]
					if v is String:
						expect_eq(said, ["shape." + v], who)
					elif not v is Dictionary and int(v) <= 1000:
						expect_eq(said, ["num.%d" % int(v)], who)
					else:
						expect(not said.is_empty(), "%s gets the focus in silence" % who)
						expect(not names.has(said) or said.is_empty(), "%s sounds like another answer: %s" % [who, said])
					names[said] = true
				solve(core, k % 2 == 0)
		await remove_guest(id)
	return done()
