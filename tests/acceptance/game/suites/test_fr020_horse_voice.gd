extends "res://tests/acceptance/game/suites/test_fr020_sounds.gd"
## FR-020 AC-3 of requirements version 4: a horse is nervous when it refuses in front of an obstacle (FR-014 AC-3), and then it
## neighs or snorts. Also the pony when it is content or gives a sign; the horse is in test_fr020_sounds.gd.


func define() -> void:
	test("FR-020 / AC-3 and FR-014 / AC-3: a nervous horse or pony neighs or snorts each time it refuses in front of an obstacle", "t_refusal")
	test("FR-020 / AC-3: the pony too is heard when it is content or gives a sign for food, water, energy or cleanliness", "t_pony_voice")


## The horse's own sounds that play now: no voice line, music, ambience or hooves.
func _neigh() -> Array:
	return _of_horse({}).filter(func(f): return not ["music", "amb", "hoof"].any(func(start): return f.get_file().begins_with(start)))


## A neigh ends in real time, while the test steps the game much faster. So every check starts from silence, and each test
## leaves silence behind for the next one.
func _quiet() -> void:
	var from := Time.get_ticks_msec()
	while not _neigh().is_empty() and Time.get_ticks_msec() - from < 8000:
		await tree().process_frame
	expect(_neigh().is_empty(), "a sound of the horse does not end: %s" % [_neigh()])


func t_refusal():
	for ride in [["horse", "7-9"], ["pony", "5-6"]]:
		if not await fresh(ride[1], ride[0]) or not await start_ride("pony"):
			return done()
		core.skip_explanation()
		await steps(1.0, 0.05)
		for time in [1, 2]:
			var who := "%s, ages %s, refusal %d" % [ride[0], ride[1], time]
			await _quiet()
			refill(core)      # a low bar would make the horse call too
			var early := false
			for i in 1200:
				if int(core.ride_state()["faults"]) >= time:
					break
				early = early or not _neigh().is_empty()
				steer(core.ride_state(), "trot")
				await step(0.05)
			if not expect_eq(core.ride_state()["faults"], time, "%s: faults without a jump" % who):
				return done()
			expect(not early, "%s: the horse is already heard on the way to the obstacle" % who)
			var sound := _neigh()
			for i in 20:      # within a second
				if not sound.is_empty():
					break
				await step(0.05)
				sound = _neigh()
			expect(not sound.is_empty(), "%s: no neigh or snort within a second; playing is %s" % [who, _playing().keys().map(func(f): return f.get_file())])
	await _quiet()
	return done()


func t_pony_voice():
	if not await fresh("7-9", "pony"):
		return done()
	core.begin_care("brush")
	core.skip_explanation()
	await _quiet()
	for i in 60:
		if core.care_stroke(true) >= 1.0:
			break
	var groomed := false
	for i in 10:
		await step(0.02)
		groomed = groomed or not _neigh().is_empty()
	expect(groomed, "a groomed pony makes no sound")
	for bar in ["food", "water", "energy", "clean"]:
		refill(core)
		await _quiet()
		core.debug_set_bar(core.selected_horse(), bar, 10.0)
		var sound := []
		for i in 100:
			await step(0.05)
			sound = _neigh()
			if not sound.is_empty():
				break
		expect(not sound.is_empty(), "low %s: the pony makes no sound within 5 s" % bar)
	refill(core)
	await _quiet()
	return done()
