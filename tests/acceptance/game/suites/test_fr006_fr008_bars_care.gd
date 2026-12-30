extends "res://tests/acceptance/game/suite.gd"
## FR-006 five bars, FR-007 care actions, FR-008 food, treats and moderation.

const TREATS := ["carrot", "apple", "bread_crust", "sugar_cube", "swede"]


func define() -> void:
	test("FR-006 / AC-1: five bars, each with its own picture so they are told apart without colour", "t_fr006_ac1")
	test("FR-006 / AC-2: from full bars no bar falls below 25 in 20 minutes without care", "t_fr006_ac2")
	test("FR-006 / AC-3: riding drains energy and cleanliness faster than standing in the stall", "t_fr006_ac3")
	test("FR-006 / AC-4: bars do not fall while the game is closed", "t_fr006_ac4")
	test("FR-006 / AC-5: a bar under 25 makes the horse signal within 5 s and its picture blink at most once a second", "t_fr006_ac5")
	test("FR-006 / AC-6: mood falls when another bar is under 25 and does not fall when all are over 50", "t_fr006_ac6")
	test("FR-007 / AC-1: brushing from 40 raises cleanliness by at least 20, never over 100, and the horse is content", "t_fr007_ac1")
	test("FR-007 / AC-2: combing mane and tail raises cleanliness and mood", "t_fr007_ac2")
	test("FR-007 / AC-3: cleaning all four hooves raises cleanliness", "t_fr007_ac3")
	test("FR-007 / AC-4: filling the water bucket raises thirst bar by at least 40", "t_fr007_ac4")
	test("FR-007 / AC-5: for ages 3-6 every stroke over the horse moves the care action forward", "t_fr007_ac5")
	test("FR-008 / AC-1: hay or oats raise the food bar by at least 30", "t_fr008_ac1")
	test("FR-008 / AC-2: each treat raises mood and the horse shows joy", "t_fr008_ac2")
	test("FR-008 / AC-3: a fourth treat within 10 minutes gives a tummy ache, a kind message and no riding", "t_fr008_ac3")
	test("FR-008 / AC-4: after 3 minutes the horse is well again and no bar is lowered for good", "t_fr008_ac4")


func stall_game(age := "7-9"):
	var core = boot(new_env())
	new_game(core, "Mari", age)
	lead(core, "stall")
	core.drain_events()
	return core


func t_fr006_ac1():
	var core = boot(new_env())
	new_game(core, "Mari", "5-6")
	var icons: Dictionary = core.bar_icons()
	var seen := {}
	for b in BARS:
		var p: String = icons.get(b, "")
		expect(p != "" and (ResourceLoader.exists(p) or FileAccess.file_exists(p)), "bar %s has no picture (%s)" % [b, p])
		seen[p] = true
	expect_eq(seen.size(), 5, "five different bar pictures")
	var bars: Dictionary = core.bars()
	for b in BARS:
		expect(bars.has(b) and float(bars[b]) >= 0.0 and float(bars[b]) <= 100.0, "bar %s in 0-100: %s" % [b, str(bars.get(b))])
	return done()


func t_fr006_ac2():
	var core = stall_game()
	refill(core)
	run(core, 20 * 60)
	var bars: Dictionary = core.bars()
	for b in BARS:
		expect(float(bars[b]) >= 25.0, "bar %s after 20 min: %s" % [b, str(bars[b])])
	return done()


func t_fr006_ac3():
	var stand = stall_game()
	set_all_bars(stand, 80.0)
	var rider = boot(new_env())
	new_game(rider, "Jaan", "7-9")
	pass_gate(rider, "arena")
	expect(bool(rider.mount()["ok"]), "mount")
	rider.ride_input("up")
	rider.ride_input("up")
	set_all_bars(rider, 80.0)
	run(stand, 60.0)
	run(rider, 60.0)
	var a: Dictionary = stand.bars()
	var b: Dictionary = rider.bars()
	expect(float(b["energy"]) < float(a["energy"]), "energy riding %s vs stall %s" % [b["energy"], a["energy"]])
	expect(float(b["clean"]) < float(a["clean"]), "cleanliness riding %s vs stall %s" % [b["clean"], a["clean"]])
	return done()


func t_fr006_ac4():
	var env := new_env()
	var core = boot(env)
	var id := new_game(core, "Mari", "7-9")
	lead(core, "stall")
	var values := {"food": 70.0, "water": 66.0, "energy": 55.0, "clean": 48.0, "mood": 90.0}
	for b in values:
		core.debug_set_bar(core.selected_horse(), b, values[b])
	core.request_quit()
	clock_now += 10 * 3600.0
	core = boot(env)
	core.select_profile(id)
	var bars: Dictionary = core.bars()
	for b in values:
		expect_near(bars.get(b), values[b], 0.01, "bar %s after 10 hours closed" % b)
	return done()


func t_fr006_ac5():
	for need in ["food", "water", "energy", "clean"]:
		var core = stall_game()
		refill(core)
		core.debug_set_bar(core.selected_horse(), need, 20.0)
		core.drain_events()
		var signalled := false
		for i in 50:
			core.advance(0.1)
			for e in core.drain_events():
				if e.get("type", "") == "horse_signal" and e.get("need", "") == need:
					signalled = true
		expect(signalled, "no horse signal for %s within 5 s" % need)
		var ind: Dictionary = core.bar_indicator(need)
		expect(bool(ind.get("blinking", false)), "%s picture is not blinking" % need)
		var hz := float(ind.get("blink_hz", 99.0))
		expect(hz > 0.0 and hz <= 1.0, "%s blink rate %s Hz, must be at most 1" % [need, hz])
		var other: Dictionary = core.bar_indicator("mood")
		expect(not bool(other.get("blinking", false)) or need == "mood", "a bar over 25 must not blink")
	return done()


func t_fr006_ac6():
	var core = stall_game()
	set_all_bars(core, 80.0)
	core.debug_set_bar(core.selected_horse(), "mood", 70.0)
	run(core, 60.0)
	expect(float(core.bars()["mood"]) >= 70.0, "mood fell although all other bars were over 50: %s" % core.bars()["mood"])
	for low in ["food", "water", "energy", "clean"]:
		var c2 = stall_game()
		set_all_bars(c2, 80.0)
		c2.debug_set_bar(c2.selected_horse(), "mood", 70.0)
		c2.debug_set_bar(c2.selected_horse(), low, 20.0)
		run(c2, 60.0)
		expect(float(c2.bars()["mood"]) < 70.0, "mood did not fall with %s under 25" % low)
	return done()


func t_fr007_ac1():
	var core = stall_game()
	refill(core)
	core.debug_set_bar(core.selected_horse(), "clean", 40.0)
	core.drain_events()
	finish_care(core, "brush")
	var c := float(core.bars()["clean"])
	expect(c >= 60.0 and c <= 100.0, "cleanliness after brushing from 40: %s" % c)
	var content := false
	for e in core.drain_events():
		if e.get("type", "") == "horse_reaction" and e.get("kind", "") == "content":
			content = true
	expect(content, "the horse shows no contentment after brushing")
	core.debug_set_bar(core.selected_horse(), "clean", 95.0)
	finish_care(core, "brush")
	expect(float(core.bars()["clean"]) <= 100.0, "cleanliness over 100")
	return done()


func t_fr007_ac2():
	var core = stall_game()
	set_all_bars(core, 60.0)
	core.debug_set_bar(core.selected_horse(), "clean", 50.0)
	core.debug_set_bar(core.selected_horse(), "mood", 50.0)
	finish_care(core, "comb")
	var bars: Dictionary = core.bars()
	expect(float(bars["clean"]) > 50.0, "cleanliness after combing: %s" % bars["clean"])
	expect(float(bars["mood"]) > 50.0, "mood after combing: %s" % bars["mood"])
	return done()


func t_fr007_ac3():
	var core = stall_game()
	set_all_bars(core, 60.0)
	core.debug_set_bar(core.selected_horse(), "clean", 50.0)
	finish_care(core, "hooves")
	expect(float(core.bars()["clean"]) > 50.0, "cleanliness after the hooves: %s" % core.bars()["clean"])
	return done()


func t_fr007_ac4():
	var core = stall_game()
	refill(core)
	core.debug_set_bar(core.selected_horse(), "water", 30.0)
	expect(core.fill_water(), "fill_water")
	run(core, 2.0)
	var w := float(core.bars()["water"])
	expect(w >= 70.0 and w <= 100.0, "thirst bar after water from 30: %s" % w)
	core.debug_set_bar(core.selected_horse(), "water", 90.0)
	core.fill_water()
	run(core, 2.0)
	expect(float(core.bars()["water"]) <= 100.0, "thirst bar over 100")
	return done()


func t_fr007_ac5():
	for age in SMALL:
		var core = stall_game(age)
		for action in ["brush", "comb", "hooves"]:
			set_all_bars(core, 30.0)
			expect(core.begin_care(action), "begin_care %s (%s)" % [action, age])
			var last := 0.0
			var finished := false
			for i in 200:
				var p := float(core.care_stroke(true))
				if not expect(p > last, "%s stroke %d did not move %s forward (%s -> %s)" % [age, i, action, last, p]):
					break
				last = p
				if p >= 1.0:
					finished = true
					break
			expect(finished, "%s %s did not finish" % [age, action])
	return done()


func t_fr008_ac1():
	for item in ["hay", "oats"]:
		var core = stall_game()
		refill(core)
		core.debug_set_bar(core.selected_horse(), "food", 30.0)
		expect(core.feed(item), "feed " + item)
		run(core, 2.0)
		var f := float(core.bars()["food"])
		expect(f >= 60.0 and f <= 100.0, "food after %s from 30: %s" % [item, f])
	return done()


func t_fr008_ac2():
	for item in TREATS:
		var core = stall_game()
		set_all_bars(core, 80.0)
		core.debug_set_bar(core.selected_horse(), "mood", 50.0)
		core.drain_events()
		expect(core.feed(item), "feed " + item)
		run(core, 2.0)
		expect(float(core.bars()["mood"]) > 50.0, "mood after %s: %s" % [item, core.bars()["mood"]])
		var happy := false
		for e in core.drain_events():
			if e.get("type", "") == "horse_reaction" and e.get("kind", "") == "happy":
				happy = true
		expect(happy, "no joy after " + item)
		expect(not bool(core.horse_status()["colic"]), "one treat must not cause a tummy ache")
	return done()


func _treats(core, n: int) -> void:
	for i in n:
		core.feed(TREATS[i % TREATS.size()])
		run(core, 60.0)


func t_fr008_ac3():
	var core = stall_game()
	refill(core)
	_treats(core, 3)
	expect(not bool(core.horse_status()["colic"]), "3 treats in 10 minutes are still fine")
	expect(bool(core.can_mount()["ok"]), "riding allowed after 3 treats")
	core.drain_events()
	core.feed("sugar_cube")
	run(core, 2.0)
	var st: Dictionary = core.horse_status()
	expect(bool(st["colic"]), "4th treat within 10 minutes must cause a tummy ache")
	expect(bool(st["resting"]), "the horse lies down to rest")
	var told := false
	for e in core.drain_events():
		if e.get("type", "") == "say":
			var t: String = texts().get(e.get("key", ""), "").to_lower()
			if t.find("maius") != -1:
				told = true
	expect(told, "the game must say kindly that too many treats make the tummy ill")
	run(core, 170.0)
	var m: Dictionary = core.can_mount()
	expect(not bool(m["ok"]), "riding must not be possible during the 3 minutes")
	expect_text_key(m.get("message_key", ""), "why the horse cannot be ridden")
	return done()


func t_fr008_ac4():
	var sick = stall_game()
	var well = stall_game()
	for c in [sick, well]:
		refill(c)
		_treats(c, 3)
	sick.feed("sugar_cube")
	run(sick, 1.0)
	run(well, 1.0)
	expect(bool(sick.horse_status()["colic"]), "4th treat must cause a tummy ache")
	run(sick, 185.0)
	run(well, 185.0)
	expect(not bool(sick.horse_status()["colic"]), "still ill after 3 minutes")
	expect(bool(sick.can_mount()["ok"]), "riding not allowed again after 3 minutes: %s" % str(sick.can_mount()))
	var a: Dictionary = sick.bars()
	var b: Dictionary = well.bars()
	for bar in BARS:
		expect(float(a[bar]) >= float(b[bar]) - 1.0, "bar %s lowered by the tummy ache: %s vs %s" % [bar, a[bar], b[bar]])
	return done()
