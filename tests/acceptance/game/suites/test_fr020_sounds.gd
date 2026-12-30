extends "res://tests/acceptance/game/ui_suite.gd"
## FR-020 AC-1 to AC-3 as far as a machine can hear: which sound files the running game plays, how fast and how loud. The
## tests look at every AudioStreamPlayer (2D and 3D too) below the main scene and tell the sounds apart by the beginning of the
## file name: music, amb (ambience), hoof. Whether they are pleasant and fitting is for a listener (UX review).

const JUMPS := 0.2             # the loudness of music and ambience may change by a fifth of the full level in 1/60 s


func define() -> void:
	test("FR-020 / AC-1: hooves sound different on grass, sand and the stable floor and faster in trot and canter, with a rider and led by hand", "t_hooves")
	test("FR-020 / AC-1 and FR-029 / AC-1: a standing horse and a paused game have no hoof sound", "t_hooves_stop")
	test("FR-020 / AC-2: music and ambience fade from one place to the next, never cut off", "t_fade")
	test("FR-020 / AC-3: the horse is heard when it is content, happy or gives a sign for food, water, energy or cleanliness", "t_horse_voice")


## Every sound that is playing: {file: {gain: 0-1, pitch}}.
func _playing() -> Dictionary:
	var out := {}
	for type in ["AudioStreamPlayer", "AudioStreamPlayer2D", "AudioStreamPlayer3D"]:
		for p in main.find_children("*", type, true, false):
			if p.playing and p.stream != null and not p.stream_paused:
				var file: String = p.stream.resource_path
				var gain := db_to_linear(p.volume_db)
				out[file] = {"gain": gain + (out[file]["gain"] if out.has(file) else 0.0), "pitch": p.pitch_scale}
	return out


## Sounds that play now but not in another moment.
func _new(now: Dictionary, before: Dictionary) -> Array:
	return now.keys().filter(func(f): return not before.has(f) and now[f]["gain"] > 0.01)


func t_hooves():
	var on := {}
	for course in ["pony", "meadow"]:
		if not await fresh("7-9") or not await start_ride(course):
			return done()
		core.skip_explanation()
		await steps(4.0, 0.05)      # music has changed, nobody speaks
		var still := _playing()
		var speeds := {}
		for gait in ["walk", "trot", "canter"]:
			set_gait(gait)
			await steps(0.3, 0.05)
			var hooves := _new(_playing(), still)
			if not expect(hooves.size() == 1, "%s, %s: one hoof sound expected, new is %s" % [course, gait, hooves]):
				return done()
			on[course] = hooves[0]
			speeds[gait] = _playing()[hooves[0]]["pitch"]
		expect(speeds["walk"] < speeds["trot"] and speeds["trot"] < speeds["canter"], "%s: the hoof sound is not faster in a faster gait: %s" % [course, speeds])
		end_ride_via_pause(core)
		core.dismount()
	expect(on["pony"] != on["meadow"], "hooves sound the same on sand and on grass: %s" % on["pony"].get_file())
	# Led by hand out of the stable, the horse walks on its floor and then on grass.
	if not await fresh("7-9"):
		return done()
	await steps(4.0, 0.05)
	var still := _playing()
	core.lead_horse_to("paddock")
	var heard_ := {}
	for i in 240:
		await step(0.05)
		for f in _new(_playing(), still):
			heard_[f] = true
		if core.location() == "paddock" and core.travel_state().is_empty():
			break
	expect(heard_.has(on["meadow"]), "a horse led over grass makes no hoof sound; new sounds on the way: %s" % [heard_.keys().map(func(f): return f.get_file())])
	expect(heard_.keys().any(func(f): return f != on["meadow"] and f != on["pony"] and f.get_file().contains("hoof")), "on the stable floor there is no hoof sound of its own; new sounds on the way: %s" % [heard_.keys().map(func(f): return f.get_file())])
	return done()


func t_hooves_stop():
	if not await fresh("7-9") or not await start_ride("pony"):
		return done()
	core.skip_explanation()
	await steps(4.0, 0.05)
	var still := _playing()
	set_gait("trot")
	await steps(0.5, 0.05)
	var hooves := _new(_playing(), still)
	if not expect(hooves.size() == 1, "no hoof sound in trot"):
		return done()
	core.pause()
	await steps(0.3, 0.05)
	expect(not _playing().has(hooves[0]), "the hooves go on sounding while the game is paused")
	core.pause_select("continue")
	await steps(0.3, 0.05)
	expect(_playing().has(hooves[0]), "after Jätka the hooves are silent")
	set_gait("halt")
	await steps(0.5, 0.05)
	expect(not _playing().has(hooves[0]), "the hooves go on sounding when the horse stands")
	return done()


func t_fade():
	if not await fresh("7-9"):
		return done()
	await steps(6.0, 0.05)
	var seen := {"stall": _playing()}
	for to in ["paddock", "stall", "arena", "ride"]:
		var before := _playing()
		var most := 0.0
		for f in before:
			most = maxf(most, before[f]["gain"])
		match to:
			"paddock":
				core.lead_horse_to("paddock")
			"stall":
				core.lead_horse_to("stall")
			"arena":
				if not await with_horse_at("paddock"):
					return done()
				core.lead_horse_to("arena")
				core.skip_explanation()
				before = _playing()
				solve(core)
			_:
				before = _playing()
				refill(core)
				core.mount()
		var last := before
		var worst := 0.0
		var what := ""
		for i in 480:
			await step()
			var now := _playing()
			for f in now.keys() + last.keys():
				if not (f.get_file().begins_with("music") or f.get_file().begins_with("amb")):
					continue      # voices, hooves and the horse start at once
				var d := absf((now[f]["gain"] if now.has(f) else 0.0) - (last[f]["gain"] if last.has(f) else 0.0))
				if d > worst:
					worst = d
					what = f.get_file()
			last = now
		seen[to] = last
		expect(worst <= JUMPS * maxf(most, 0.1), "to %s: %s starts or stops at once instead of fading (its loudness jumps by %.0f %%)" % [to, what, 100.0 * worst / maxf(most, 0.1)])
	# Since version 6 the birds sing everywhere, and the chewing gets quieter with the distance (AC-8, test_fr020_distance.gd).
	var chewing := func(place: String) -> float:
		var gain := 0.0
		for f in seen[place]:
			if f.get_file().begins_with("amb_stall"):
				gain += seen[place][f]["gain"]
		return gain
	expect(chewing.call("paddock") < chewing.call("stall") - 0.1, "the chewing is as loud in the paddock (%.2f) as at the stable (%.2f)" % [chewing.call("paddock"), chewing.call("stall")])
	expect(_new(seen["ride"], seen["arena"]).size() >= 1, "riding sounds the same as walking")
	return done()


func t_horse_voice():
	if not await fresh("7-9"):
		return done()
	core.begin_care("brush")
	core.skip_explanation()
	await steps(6.0, 0.05)
	var calm := _playing()
	for i in 60:
		if core.care_stroke(true) >= 1.0:
			break
	await _horse_heard(calm, "a groomed horse")
	core.feed("carrot")
	await _horse_heard(calm, "a horse with a treat")
	for bar in ["food", "water", "energy", "clean"]:
		refill(core)
		await _silence(calm)
		core.debug_set_bar(core.selected_horse(), bar, 10.0)
		var sound := []
		for i in 100:
			await step(0.05)
			sound = _of_horse(calm)
			if not sound.is_empty():
				break
		expect(not sound.is_empty(), "low %s: the horse makes no sound within 5 s" % bar)
	refill(core)
	return done()


## New sounds that are no voice line.
func _of_horse(calm: Dictionary) -> Array:
	return _new(_playing(), calm).filter(func(f): return not f.begins_with(VOICE_DIR))


func _horse_heard(calm: Dictionary, who: String) -> void:
	for i in 10:
		await step(0.02)
		if not _of_horse(calm).is_empty():
			return
	fail("%s makes no sound" % who)


## Sounds end in real time, so this waits for them.
func _silence(calm: Dictionary) -> void:
	var from := Time.get_ticks_msec()
	while not _of_horse(calm).is_empty() and Time.get_ticks_msec() - from < 8000:
		await tree().process_frame
