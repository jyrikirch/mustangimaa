extends "res://tests/acceptance/game/suite.gd"
## FR-013 riding, FR-014 jump timing, FR-015 courses and stars, FR-016 second course, FR-017 awards.

const WINDOWS := {"3-4": 0.60, "5-6": 0.60, "7-9": 0.35, "10-12": 0.25, "13+": 0.18}
const TARGETS := {"pony": {"7-9": 60.0, "10-12": 50.0, "13+": 45.0}, "meadow": {"7-9": 90.0, "10-12": 75.0, "13+": 65.0}}
const GAITS := ["halt", "walk", "trot", "canter"]


func define() -> void:
	test("FR-013 / AC-1: the rider wears a helmet; the first time a voice explains why", "t_fr013_ac1")
	test("FR-013 / AC-2: ages 7+ speed up one gait, slow down, stop and turn with the arrows and the reins move", "t_fr013_ac2")
	test("FR-013 / AC-3: ages 3-6 the horse goes along the course by itself and never leaves it", "t_fr013_ac3")
	test("FR-013 / AC-4: a horse with tummy ache or energy under 10 does not let the rider on and the game says why", "t_fr013_ac4")
	test("FR-013 / AC-5: the pony rides and jumps like the horse", "t_fr013_ac5")
	test("FR-014 / AC-1: a jump inside the window is clean (windows 0.60/0.60/0.35/0.25/0.18 s)", "t_fr014_ac1")
	test("FR-014 / AC-2: a jump before or after the window knocks the rail down, one fault, nobody falls", "t_fr014_ac2")
	test("FR-014 / AC-3: no jump: the horse stops, one fault, the game says Vajuta hüpet and the horse tries again", "t_fr014_ac3")
	test("FR-014 / AC-4: the obstacle glows in the window for ages 3-9 and never for 10+", "t_fr014_ac4")
	test("FR-015 / AC-1: crossing the finish shows time with one decimal, faults, stars and spoken praise", "t_fr015_ac1")
	test("FR-015 / AC-2: time star at or under the target time for 7+, always for 3-6", "t_fr015_ac2")
	test("FR-015 / AC-3: clean star only with no faults", "t_fr015_ac3")
	test("FR-015 / AC-4: mood star when mood is at least 50 at the finish", "t_fr015_ac4")
	test("FR-015 / AC-5: a better result (more stars, then faster) is saved as the horse's best on that course", "t_fr015_ac5")
	test("FR-015 / AC-6: ending a ride from the Esc menu gives no result and no penalty", "t_fr015_ac6")
	test("FR-015: two courses: Ponirada 4 low bars 30-40 cm, Niidurada 6 obstacles 50-60 cm with one turn", "t_fr015_courses")
	test("FR-016 / AC-1: three stars on Ponirada opens Niidurada with a spoken message", "t_fr016_ac1")
	test("FR-016 / AC-2: Niidurada opens after 5 finished Ponirada rides even without three stars", "t_fr016_ac2")
	test("FR-017 / AC-1: the first finished ride on a course gives its rosette", "t_fr017_ac1")
	test("FR-017 / AC-2: 1, 2 or 3 stars give the bronze, silver or gold medal of the course once", "t_fr017_ac2")
	test("FR-017 / AC-3: gold on both courses gives the cup", "t_fr017_ac3")
	test("FR-017 / AC-4: awards are in the trophy cabinet with the course name, read aloud", "t_fr017_ac4")


func ride_game(age: String, name := "Mari"):
	var core = boot(new_env())
	new_game(core, name, age)
	refill(core)
	return core


func full_ride(core, course: String, plan: Array) -> Dictionary:
	refill(core)
	if not to_course(core, course):
		return {"result": {}, "events": [], "seconds": 0.0}
	core.drain_events()
	var r := ride(core, plan)
	expect(not r["result"].is_empty(), "%s ride did not finish (plan %s)" % [course, str(plan)])
	return r


# ------------------------------------------------------------------ FR-013

func t_fr013_ac1():
	var core = ride_game("7-9")
	pass_gate(core, "arena")
	core.drain_events()
	expect(bool(core.mount()["ok"]), "mount")
	expect_eq(core.rider_state().get("helmet", false), true, "helmet on")
	var ex := events_of(core.drain_events(), "explain").filter(func(e): return e.get("topic", "") == "helmet")
	expect_eq(ex.size(), 1, "helmet explanation the first time")
	for e in ex:
		expect_text_key(e.get("key", ""), "helmet explanation")
	core.dismount()
	core.mount()
	expect_eq(core.rider_state().get("helmet", false), true, "helmet on the second time")
	var ex2 := events_of(core.drain_events(), "explain").filter(func(e): return e.get("topic", "") == "helmet")
	expect_eq(ex2.size(), 0, "helmet explanation only the first time")
	return done()


func t_fr013_ac2():
	for age in ["7-9", "13+"]:
		var core = ride_game(age)
		pass_gate(core, "arena")
		expect(bool(core.mount()["ok"]), "mount")
		var g: String = core.ride_state().get("gait", "")
		var i := GAITS.find(g)
		expect(i >= 0, "unknown gait " + g)
		while i < 3:
			core.ride_input("up")
			core.advance(0.5)
			var now: String = core.ride_state()["gait"]
			expect_eq(now, GAITS[i + 1], "up from %s (%s)" % [GAITS[i], age])
			expect_eq(core.ride_state().get("reins", ""), "faster", "reins move when speeding up")
			i += 1
		while i > 0:
			core.ride_input("down")
			core.advance(0.5)
			expect_eq(core.ride_state()["gait"], GAITS[i - 1], "down from %s (%s)" % [GAITS[i], age])
			expect_eq(core.ride_state().get("reins", ""), "slower", "reins move when slowing down")
			i -= 1
		core.ride_input("up")
		core.advance(0.5)
		for dir in ["left", "right"]:
			var h0 := float(core.ride_state()["heading"])
			core.ride_input(dir, true)
			run(core, 1.0, 0.1)
			core.ride_input(dir, false)
			var d := wrapf(float(core.ride_state()["heading"]) - h0, -180.0, 180.0)
			if dir == "left":
				expect(d < -1.0, "left must turn left (heading change %s)" % d)
			else:
				expect(d > 1.0, "right must turn right (heading change %s)" % d)
			expect_eq(core.ride_state().get("reins", ""), dir, "reins move when turning " + dir)
	return done()


func t_fr013_ac3():
	for age in SMALL:
		var core = ride_game(age)
		to_course(core, "pony")
		run(core, 1.0, 0.1)
		var s1: Dictionary = core.ride_state()
		run(core, 1.0, 0.1)
		var s2: Dictionary = core.ride_state()
		expect(float(s2["progress"]) > float(s1["progress"]), "the horse must move by itself (%s)" % age)
		expect(s1["gait"] != "halt" and s1["gait"] == s2["gait"], "steady pace expected, got %s then %s" % [s1["gait"], s2["gait"]])
		core.ride_input("left", true)
		run(core, 3.0, 0.1)
		var s3: Dictionary = core.ride_state()
		core.ride_input("left", false)
		expect_eq(s3.get("on_track", false), true, "turning must not take the horse off the course (%s)" % age)
		expect(float(s3["progress"]) > float(s2["progress"]), "still moving along the course while turning")
	return done()


func t_fr013_ac4():
	var core = ride_game("7-9")
	pass_gate(core, "arena")
	core.debug_set_bar(core.selected_horse(), "energy", 5.0)
	var m: Dictionary = core.mount()
	expect(not bool(m["ok"]), "a horse with energy 5 must not let the rider on")
	expect_text_key(m.get("message_key", ""), "what the tired horse needs")
	expect_eq(core.rider_state().get("mounted", true), false, "rider is not mounted")
	core.debug_set_bar(core.selected_horse(), "energy", 80.0)
	expect(bool(core.mount()["ok"]), "mount allowed with energy 80")
	var c2 = ride_game("7-9")
	lead(c2, "stall")
	for item in ["carrot", "apple", "swede", "sugar_cube"]:
		c2.feed(item)
		run(c2, 30.0)
	var m2: Dictionary = c2.can_mount()
	expect(not bool(m2["ok"]), "a horse with tummy ache must not let the rider on")
	expect_text_key(m2.get("message_key", ""), "what the ill horse needs")
	return done()


func t_fr013_ac5():
	var times := {}
	for type in ["pony", "horse"]:
		var core = boot(new_env())
		new_game(core, "Mari", "5-6")
		core.select_horse(horse_of_type(core, type)["id"])
		var r := full_ride(core, "pony", ["clean", "clean", "clean", "clean"])
		var res: Dictionary = r["result"]
		expect_eq(res.get("faults", -1), 0, "%s clean round" % type)
		times[type] = float(res.get("time", -1.0))
	expect_near(times.get("pony", -1.0), times.get("horse", -100.0), 0.5, "the pony rides the course like the horse (time)")
	return done()


# ------------------------------------------------------------------ FR-014

func t_fr014_ac1():
	var core = boot(new_env())
	for age in AGE_GROUPS:
		expect_near(core.jump_window(age), WINDOWS[age], 0.001, "jump window for " + age)
	for age in AGE_GROUPS:
		var c = ride_game(age)
		to_course(c, "pony")
		var w: float = WINDOWS[age]
		var e := jump_at(c, w * 0.5)
		expect_eq(e.get("clean", false), true, "early side inside the window (%s)" % age)
		expect_eq(int(c.ride_state()["faults"]), 0, "faults after a clean jump (%s)" % age)
		var e2 := jump_at(c, -w * 0.5)
		expect_eq(e2.get("clean", false), true, "late side inside the window (%s)" % age)
		end_ride_via_pause(c)
	return done()


func t_fr014_ac2():
	for age in AGE_GROUPS:
		var w: float = WINDOWS[age]
		for at in [w * 1.5, -(w + 0.1)]:
			var c = ride_game(age)
			to_course(c, "pony")
			var e := jump_at(c, at)
			expect_eq(e.get("clean", true), false, "jump %.2f s from the ideal must knock the rail (%s)" % [at, age])
			var st: Dictionary = c.ride_state()
			expect_eq(int(st["faults"]), 1, "one fault (%s, %.2f)" % [age, at])
			expect_eq(st.get("on_course", false), true, "the ride goes on (%s)" % age)
			expect_eq(c.rider_state().get("mounted", false), true, "the rider does not fall (%s)" % age)
			end_ride_via_pause(c)
	return done()


func t_fr014_ac3():
	var c = ride_game("5-6")
	to_course(c, "pony")
	var refusal := {}
	for i in 6000:
		c.advance(0.05)
		for e in c.drain_events():
			if e.get("type", "") == "refusal":
				refusal = e
		if not refusal.is_empty():
			break
	expect(not refusal.is_empty(), "no refusal when jump was not pressed")
	expect_eq(int(c.ride_state()["faults"]), 1, "a refusal is one fault")
	var t: String = texts().get(refusal.get("key", ""), "").to_lower()
	expect(t.find("vajuta hüpet") != -1, "the game must say 'Vajuta hüpet!', got: " + t)
	expect_eq(c.rider_state().get("mounted", false), true, "the rider stays on")
	var again := false
	for i in 3000:
		c.advance(0.01)
		if float(c.ride_state().get("takeoff_in", -1.0)) > 1.0:
			again = true
			break
	expect(again, "the horse must take a new run towards the obstacle")
	var e2 := jump_at(c, 0.0)
	expect_eq(e2.get("clean", false), true, "the horse takes a new run and can jump")
	return done()


func t_fr014_ac4():
	for age in AGE_GROUPS:
		var c = ride_game(age)
		to_course(c, "pony")
		var w: float = WINDOWS[age]
		var glow_in := false
		var glow_out := false
		var t := 0.0
		var last_up := -1.0
		while t < 300.0:
			var st: Dictionary = c.ride_state()
			if OLDER.has(age) and st.get("gait", "") != "canter" and t - last_up >= 0.5:
				c.ride_input("up")
				last_up = t
			var ti := float(st.get("takeoff_in", 999.0))
			if ti <= 0.0:
				break
			if ti <= w * 0.9 and bool(st.get("obstacle_glow", false)):
				glow_in = true
			if ti > w * 2.0 and ti < 5.0 and bool(st.get("obstacle_glow", false)):
				glow_out = true
			c.advance(0.01)
			t += 0.01
		if age in ["3-4", "5-6", "7-9"]:
			expect(glow_in, "obstacle must glow in the window (%s)" % age)
			expect(not glow_out, "obstacle must not glow outside the window (%s)" % age)
		else:
			expect(not glow_in and not glow_out, "no glow for " + age)
		end_ride_via_pause(c)
	return done()


# ------------------------------------------------------------------ FR-015

func t_fr015_ac1():
	var core = ride_game("5-6")
	var r := full_ride(core, "pony", ["clean", "clean", "clean", "clean"])
	var res: Dictionary = r["result"]
	var t := float(res.get("time", -1.0))
	expect(t > 0.0, "time missing")
	expect(absf(t * 10.0 - roundf(t * 10.0)) < 0.0001, "time must have one decimal: %s" % t)
	var tt: String = str(res.get("time_text", ""))
	var re := RegEx.create_from_string("^[0-9]+,[0-9]")
	expect(re.search(tt) != null, "time text must use a decimal comma with one decimal: '%s'" % tt)
	expect_eq(res.get("faults", -1), 0, "faults")
	expect(res.get("stars", null) is Dictionary, "stars missing")
	expect_eq(res.get("star_count", -1), 3, "three stars for a clean round of a 5-6 rider on a happy horse")
	expect(events_of(r["events"], "praise").size() > 0, "no spoken praise at the finish")
	return done()


func t_fr015_ac2():
	var core = boot(new_env())
	for course in ["pony", "meadow"]:
		for age in OLDER:
			var target: float = TARGETS[course][age]
			expect_near(core.target_time(course, age), target, 0.001, "target time %s %s" % [course, age])
			expect_eq(core.score_ride(course, age, target, 0, 80)["time"], true, "time star at the target (%s %s)" % [course, age])
			expect_eq(core.score_ride(course, age, target - 5.0, 0, 80)["time"], true, "time star under the target")
			expect_eq(core.score_ride(course, age, target + 0.1, 0, 80)["time"], false, "no time star over the target (%s %s)" % [course, age])
		for age in SMALL:
			expect_eq(core.score_ride(course, age, 999.0, 0, 80)["time"], true, "time star always for " + age)
	return done()


func t_fr015_ac3():
	var core = boot(new_env())
	expect_eq(core.score_ride("pony", "7-9", 40.0, 0, 80)["clean"], true, "clean star with 0 faults")
	expect_eq(core.score_ride("pony", "7-9", 40.0, 1, 80)["clean"], false, "no clean star with 1 fault")
	var c = ride_game("3-4")
	var r := full_ride(c, "pony", ["early", "clean", "clean", "clean"])
	expect_eq(r["result"].get("faults", -1), 1, "faults with one early jump")
	expect_eq(r["result"].get("stars", {}).get("clean", true), false, "no clean star in a ride with a fault")
	return done()


func t_fr015_ac4():
	var core = boot(new_env())
	expect_eq(core.score_ride("pony", "7-9", 40.0, 0, 50)["mood"], true, "mood star at mood 50")
	expect_eq(core.score_ride("pony", "7-9", 40.0, 0, 49.9)["mood"], false, "no mood star under 50")
	var c = ride_game("3-4")
	var r := full_ride(c, "pony", ["clean", "clean", "clean", "clean"])
	expect_eq(r["result"].get("stars", {}).get("mood", false), true, "mood star with a happy horse")
	return done()


func t_fr015_ac5():
	var core = ride_game("5-6")
	var hid: String = core.selected_horse()
	var a := full_ride(core, "pony", ["none", "clean", "clean", "clean"])
	var b := full_ride(core, "pony", ["early", "clean", "clean", "clean"])
	var ta := float(a["result"].get("time", 0.0))
	var tb := float(b["result"].get("time", 0.0))
	expect_eq(a["result"].get("star_count", 0), 2, "refusal round stars")
	expect_eq(b["result"].get("star_count", 0), 2, "early-jump round stars")
	expect(tb < ta, "a refusal must cost time (%s vs %s)" % [ta, tb])
	expect_near(core.best_result(hid, "pony").get("time", -1.0), tb, 0.05, "faster round with equal stars becomes the best")
	full_ride(core, "pony", ["none", "clean", "clean", "clean"])
	expect_near(core.best_result(hid, "pony").get("time", -1.0), tb, 0.05, "a slower round does not replace the best")
	var d := full_ride(core, "pony", ["clean", "clean", "clean", "clean"])
	var best: Dictionary = core.best_result(hid, "pony")
	expect_eq(best.get("star_count", 0), 3, "three stars become the best")
	expect_near(best.get("time", -1.0), float(d["result"].get("time", 0.0)), 0.05, "best time of the three-star round")
	expect(core.best_result(horse_of_type(core, "pony")["id"], "pony").is_empty(), "the other horse has no result on the course")
	return done()


func t_fr015_ac6():
	var core = ride_game("7-9")
	to_course(core, "pony")
	run(core, 3.0, 0.1)
	var bars_before: Dictionary = core.bars()
	core.pause()
	var ids: Array = core.pause_menu().map(func(x): return x.get("id", ""))
	expect(ids.has("end_ride"), "pause menu on a course needs End ride: " + str(ids))
	core.pause_select("end_ride")
	expect_eq(core.ride_state().get("on_course", true), false, "the ride ended")
	expect(core.last_ride_result().is_empty(), "no result after ending the ride")
	expect(core.best_result(core.selected_horse(), "pony").is_empty(), "no best result after ending the ride")
	expect(core.awards().is_empty(), "no award after ending the ride")
	var bars_after: Dictionary = core.bars()
	for b in BARS:
		expect(float(bars_after[b]) >= float(bars_before[b]) - 0.5, "bar %s penalised by ending the ride" % b)
	return done()


func t_fr015_courses():
	var core = boot(new_env())
	var by_id := {}
	for c in core.courses():
		by_id[c["id"]] = c
	expect_eq(by_id.keys().size(), 2, "two courses")
	var p: Dictionary = by_id.get("pony", {})
	var m: Dictionary = by_id.get("meadow", {})
	expect_eq(p.get("obstacles", 0), 4, "Ponirada obstacles")
	expect_eq(p.get("location", ""), "arena", "Ponirada on the arena")
	for h in p.get("heights_cm", []):
		expect(float(h) >= 30.0 and float(h) <= 40.0, "Ponirada height %s" % h)
	expect_eq(p.get("heights_cm", []).size(), 4, "a height per Ponirada obstacle")
	expect_eq(m.get("obstacles", 0), 6, "Niidurada obstacles")
	expect_eq(m.get("location", ""), "meadow", "Niidurada on the meadow")
	expect_eq(m.get("turns", 0), 1, "Niidurada turns")
	for h in m.get("heights_cm", []):
		expect(float(h) >= 50.0 and float(h) <= 60.0, "Niidurada height %s" % h)
	expect_eq(m.get("heights_cm", []).size(), 6, "a height per Niidurada obstacle")
	expect_eq(texts().get(p.get("name_key", ""), ""), "Ponirada", "Ponirada name")
	expect_eq(texts().get(m.get("name_key", ""), ""), "Niidurada", "Niidurada name")
	return done()


# ------------------------------------------------------------------ FR-016

func t_fr016_ac1():
	var core = ride_game("5-6")
	expect_eq(core.course_unlocked("pony"), true, "Ponirada open from the start")
	expect_eq(core.course_unlocked("meadow"), false, "Niidurada closed at the start")
	var r := full_ride(core, "pony", ["clean", "clean", "clean", "clean"])
	expect_eq(r["result"].get("star_count", 0), 3, "three-star round")
	run(core, 2.0)
	var evs: Array = r["events"] + core.drain_events()
	expect_eq(core.course_unlocked("meadow"), true, "Niidurada opens after three stars")
	var un := events_of(evs, "course_unlocked")
	expect(un.size() == 1 and un[0].get("course", "") == "meadow", "course_unlocked event for the meadow: " + str(un))
	if un.size() == 1:
		expect_text_key(un[0].get("key", ""), "spoken news about Niidurada")
	return done()


func t_fr016_ac2():
	var core = ride_game("5-6")
	for i in 5:
		expect_eq(core.course_unlocked("meadow"), false, "Niidurada closed after %d rides" % i)
		var r := full_ride(core, "pony", ["early", "clean", "clean", "clean"])
		expect(int(r["result"].get("star_count", 3)) < 3, "round %d must have fewer than 3 stars" % i)
	expect_eq(core.course_unlocked("meadow"), true, "Niidurada opens after 5 finished rides")
	return done()


# ------------------------------------------------------------------ FR-017

func _awards(core, type: String, course := "") -> Array:
	return core.awards().filter(func(a): return a.get("type", "") == type and (course == "" or a.get("course", "") == course))


func t_fr017_ac1():
	var core = ride_game("5-6")
	expect(core.awards().is_empty(), "no awards at the start")
	full_ride(core, "pony", ["early", "clean", "clean", "clean"])
	expect_eq(_awards(core, "rosette", "pony").size(), 1, "Ponirada rosette after the first finished ride")
	full_ride(core, "pony", ["early", "clean", "clean", "clean"])
	expect_eq(_awards(core, "rosette", "pony").size(), 1, "only one rosette per course")
	return done()


func t_fr017_ac2():
	var core = ride_game("5-6")
	refill(core)
	to_course(core, "pony")
	core.debug_set_bar(core.selected_horse(), "mood", 5.0)
	core.drain_events()
	var one := ride(core, ["early", "clean", "clean", "clean"])
	expect_eq(one["result"].get("star_count", 0), 1, "a one-star round (fault, unhappy horse)")
	var tiers := _awards(core, "medal", "pony").map(func(a): return a.get("tier", ""))
	expect_eq(tiers, ["bronze"], "bronze medal for one star")
	full_ride(core, "pony", ["early", "clean", "clean", "clean"])
	full_ride(core, "pony", ["early", "clean", "clean", "clean"])
	tiers = _awards(core, "medal", "pony").map(func(a): return a.get("tier", ""))
	tiers.sort()
	expect_eq(tiers, ["bronze", "silver"], "one silver medal for two stars, given once")
	full_ride(core, "pony", ["clean", "clean", "clean", "clean"])
	tiers = _awards(core, "medal", "pony").map(func(a): return a.get("tier", ""))
	tiers.sort()
	expect_eq(tiers, ["bronze", "gold", "silver"], "gold medal for three stars")
	return done()


func t_fr017_ac3():
	var core = ride_game("5-6")
	full_ride(core, "pony", ["clean", "clean", "clean", "clean"])
	expect_eq(_awards(core, "trophy").size(), 0, "no cup with one gold")
	full_ride(core, "meadow", ["clean", "clean", "clean", "clean", "clean", "clean"])
	expect_eq(_awards(core, "medal", "meadow").filter(func(a): return a.get("tier", "") == "gold").size(), 1, "Niidurada gold")
	expect_eq(_awards(core, "trophy").size(), 1, "cup for gold on both courses")
	return done()


func t_fr017_ac4():
	var core = ride_game("5-6")
	full_ride(core, "pony", ["clean", "clean", "clean", "clean"])
	var aw: Array = core.awards()
	expect(aw.size() >= 2, "rosette and medal expected")
	for a in aw:
		expect_text_key(a.get("label_key", ""), "award label")
		var label: String = str(a.get("label", ""))
		if a.get("course", "") == "pony":
			expect(label.to_lower().find("ponirada") != -1, "award label must name the course: " + label)
	return done()
