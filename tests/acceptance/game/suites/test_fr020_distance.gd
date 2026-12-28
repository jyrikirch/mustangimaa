extends "res://tests/acceptance/game/suites/test_fr020_sounds.gd"
## FR-020 AC-2, AC-8 and AC-9 of requirements version 6: chewing (amb_stall*) gets quieter with the distance to the nearest horse in its
## box, bird song (amb_birds*) is even everywhere, and the horse's voice and hooves do not depend on the distance.
## Loudness is what reaches the ear as far as the game sets it: the volume of the players times that of all buses on the way.
## 1.0 is a sound at full level with every slider at 100.

const CHEWING := "amb_stall"
const BIRDS := "amb_birds"
const FAR := Vector2(52, -34)       # open ground, about 75 m from the boxes
const NOTHING := 0.005


func define() -> void:
	test("FR-020 / AC-2: bird song is heard everywhere outside, at the stable and while riding, without a break and evenly, together with the chewing", "t_birds")
	test("FR-020 / AC-8: chewing is loud beside the box, quieter with every metre and silent from 20 m on, and two horses are no louder than one", "t_distance")
	test("FR-020 / AC-8: when the distance changes suddenly, the chewing swells and dies away in 0.5 to 2 s", "t_sudden")
	test("FR-020 / AC-8: without an open player there is no chewing", "t_no_player")
	test("FR-020 / AC-8 and AC-4: the parent's sound volume scales the chewing, the music volume does not", "t_parent_volume")
	test("FR-020 / AC-9: neighing, snorting and hooves are as loud far from the boxes as beside them", "t_not_by_distance")


## The next test finds the character in the stall, also when this one failed.
func end_test() -> Array:
	if is_instance_valid(main) and core != null and core.screen() == "farm" and not core.rider_state()["mounted"]:
		for to in ["paddock", "stall"]:
			core.travel_to(to)
			for i in 60:
				tick(0.1)
	return super()


# ---------------------------------------------------------------- measuring

func _bus(name: String) -> float:
	var out := 1.0
	for i in 20:      # a bus sends to one before it, so this ends at Master
		var at := AudioServer.get_bus_index(name)
		if at < 0:
			at = 0
		if AudioServer.is_bus_mute(at):
			return 0.0
		out *= db_to_linear(AudioServer.get_bus_volume_db(at))
		if at == 0:
			break
		name = AudioServer.get_bus_send(at)
	return out


## The players that sound now, of files that `is_it` picks by name.
func _players(is_it: Callable) -> Array:
	var out := []
	for type in ["AudioStreamPlayer", "AudioStreamPlayer2D", "AudioStreamPlayer3D"]:
		for p in main.find_children("*", type, true, false):
			if p.playing and p.stream != null and not p.stream_paused and not p.is_queued_for_deletion() and is_it.call(p.stream.resource_path):
				if type != "AudioStreamPlayer":
					fail("%s is played by an %s: how loud that is no test can tell; set volume_db yourself" % [p.stream.resource_path.get_file(), type])
				out.append(p)
	return out


func _loud(is_it: Callable) -> float:
	var sum := 0.0
	for p in _players(is_it):
		sum += db_to_linear(p.volume_db) * _bus(p.bus)
	return sum


func _named(start: String) -> Callable:
	return func(path: String) -> bool: return path.get_file().begins_with(start)


## Chewing as a part of the parent's sound volume.
func _chewing() -> float:
	return _loud(_named(CHEWING)) / maxf(_bus("SFX"), 0.0001)


func _birds() -> float:
	return _loud(_named(BIRDS)) / maxf(_bus("SFX"), 0.0001)


## The boxes, west to east: [{id, at}]. Both horses must stand in them.
func _boxes() -> Array:
	var out := core.horses().map(func(h): return {"id": h["id"], "at": flat(world.horse_node(h["id"]).global_position)}) as Array
	out.sort_custom(func(a, b): return a["at"].x < b["at"].x)
	expect(out.size() == 2 and out[0]["at"].distance_to(out[1]["at"]) > 2.0, "two horses in two boxes expected: %s" % [out])
	return out


func _stand(p: Vector2) -> bool:
	world.debug_place_player(p)
	await step(0.0)
	return expect(flat(world.player().global_position).distance_to(p) < 0.1, "nobody can stand at %s" % p)


## The loudness at a spot, after everything had time to swell or die away.
func _chewing_at(p: Vector2) -> float:
	if not await _stand(p):
		return NAN
	await steps(2.2, 0.05)
	return _chewing()


## The nearest spot straight south of a box where somebody can stand.
func _beside(box: Vector2) -> Vector2:
	for i in range(15, 60):
		var p := box + Vector2(0, i * 0.05)
		world.debug_place_player(p)
		await step(0.0)
		if flat(world.player().global_position).distance_to(p) < 0.01:
			return p
	fail("nobody can stand within 3 m south of the box at %s" % box)
	return box


# ---------------------------------------------------------------- AC-2

var _bird_at := NAN                 # how far the bird song has been played
var _bird_least := INF
var _bird_most := 0.0
var _bird_again := ""


func _hear_birds(where: String) -> void:
	var now := _birds()
	_bird_least = minf(_bird_least, now)
	_bird_most = maxf(_bird_most, now)
	var players := _players(_named(BIRDS))
	if players.is_empty():
		return
	var at: float = players[0].get_playback_position()
	# Going back is a new start, unless the file has come to its end.
	if not is_nan(_bird_at) and at < _bird_at - 0.5 and _bird_at < players[0].stream.get_length() - 3.0 and _bird_again == "":
		_bird_again = where
	_bird_at = at


func t_birds():
	if not await fresh("7-9"):
		return done()
	await steps(3.0, 0.05)
	expect(_birds() > 0.1, "at the stable no bird song is heard")
	expect(_chewing() > 0.1, "at the stable no chewing is heard")
	var go := func(where: String, seconds: float):
		for i in roundi(seconds / 0.05):
			await step(0.05)
			_hear_birds(where)
	await go.call("at the stable", 0.5)
	core.lead_horse_to("paddock")
	await go.call("on the way to the paddock", 6.0)
	core.lead_horse_to("arena")
	core.skip_explanation()
	await go.call("at the gate", 1.0)
	solve(core)
	await go.call("in the arena", 3.0)
	refill(core)
	if not expect(bool(core.mount()["ok"]), "could not mount"):
		return done()
	core.skip_explanation()
	core.start_course("pony")
	set_gait("trot")
	await go.call("riding in the arena", 4.0)
	expect(_chewing() <= NOTHING, "riding in the arena, over 20 m from the boxes, the chewing is still heard (%.2f)" % _chewing())
	end_ride_via_pause(core)
	core.dismount()
	core.travel_to("meadow")
	await go.call("in the meadow", 6.0)
	core.lead_horse_to("stall")
	await go.call("back at the stable", 6.0)
	if not await start_ride("meadow"):
		return done()
	set_gait("canter")
	await go.call("riding in the meadow", 3.0)
	expect(_bird_least > 0.1 and _bird_most - _bird_least <= 0.05 * _bird_most, "the bird song is not even: it goes from %.2f to %.2f" % [_bird_least, _bird_most])
	expect(_bird_again == "", "the bird song breaks off and begins again %s" % _bird_again)
	return done()


# ---------------------------------------------------------------- AC-8

func t_distance():
	if not await fresh("7-9"):
		return done()
	var boxes := _boxes()
	if has_problems():
		return done()
	var west: Vector2 = boxes[0]["at"]
	var east: Vector2 = boxes[1]["at"]
	var close := await _beside(west)
	expect(close.distance_to(west) < 2.4, "the nearest spot to a box is %.1f m away; 2.2 m in the game of version 5" % close.distance_to(west))
	expect(await _chewing_at(close) >= 0.9, "%.1f m from the horse the chewing is at %.0f %%; it is full up to 2 m, so at least 90 %% here" % [close.distance_to(west), 100.0 * _chewing()])
	for limit in [[5.0, 0.60, 0.85], [10.0, 0.25, 0.50], [20.05, 0.0, NOTHING], [28.0, 0.0, NOTHING]]:
		var now := await _chewing_at(west + Vector2(0, limit[0]))
		expect(now >= limit[1] and now <= limit[2], "%.0f m from the nearest horse the chewing is at %.0f %%, allowed %.0f-%.0f %%" % [limit[0], 100.0 * now, 100.0 * limit[1], 100.0 * limit[2]])
	# Quieter all the way out.
	var last := INF
	for d in [2.3, 3.0, 4.0, 6.0, 8.0, 11.0, 13.0, 15.0, 17.0, 19.0]:
		var now := await _chewing_at(west + Vector2(0, d))
		expect(now < last - 0.001, "%.1f m away the chewing (%.3f) is not quieter than nearer (%.3f)" % [d, now, last])
		last = now
	expect(await _chewing_at(FAR) <= NOTHING, "in the far field the chewing is still heard")
	# The distance is to the nearest horse, in any direction: as far to the side of the boxes as to the south.
	var aside := west + Vector2(-6.0, 8.0)
	expect_near(await _chewing_at(aside), await _chewing_at(west + Vector2(0, 10.0)), 0.03, "10 m south-west and 10 m south of the box")
	# Between the boxes both horses are equally near, and then one of them is led away.
	var middle := (west + east) / 2.0 + Vector2(0, 5.0)
	var both := await _chewing_at(middle)
	var near_east := await _chewing_at(east + Vector2(0, west.distance_to(east) + 1.0))
	core.select_horse(boxes[0]["id"])
	core.lead_horse_to("paddock")
	_until_location("paddock")
	var one := await _chewing_at(middle)
	expect_near(one, both, 0.02, "between the boxes with one horse at home, against both")
	# In front of the empty box the other horse counts.
	var aside_far := sqrt(pow(west.distance_to(east) + 1.0, 2) - pow(west.distance_to(east), 2))
	expect_near(await _chewing_at(west + Vector2(0, aside_far)), near_east, 0.03, "in front of the empty box, %.1f m from the horse in the other one" % (west.distance_to(east) + 1.0))
	# The horse that was led away is no source of chewing itself.
	expect(await _chewing_at(Vector2(0, 14)) <= 0.35, "beside the horse in the paddock, 20 m from the boxes, the chewing is loud")
	return done()


## Lets the game run until the chewing has settled; checks that it goes there without a jump and returns the seconds until 95 % of
## the way.
func _settles(who: String, seconds := 3.0, dt := DT) -> float:
	var curve := [_chewing()]
	for i in roundi(seconds / dt):
		await step(dt)
		curve.append(_chewing())
	var worst := 0.0
	for i in curve.size() - 1:
		worst = maxf(worst, absf(curve[i + 1] - curve[i]))
	expect(worst <= 0.1, "%s: the chewing jumps by %.0f %% of full in one frame" % [who, 100.0 * worst])
	var way: float = curve[-1] - curve[0]
	for i in curve.size():
		if absf(curve[i] - curve[0]) >= 0.95 * absf(way):
			return i * dt
	return INF


func t_sudden():
	if not await fresh("7-9"):
		return done()
	var boxes := _boxes()
	if has_problems():
		return done()
	var close := await _beside(boxes[0]["at"])
	await _chewing_at(FAR)
	for dt in [DT, 1.0 / 30.0]:
		for to in [close, FAR]:
			var who := "suddenly %s the horses, %d frames a second" % ["beside" if to == close else "far from", roundi(1.0 / dt)]
			var from := _chewing()
			world.debug_place_player(to)
			var seconds := await _settles(who, 3.0, dt)
			expect(absf(_chewing() - from) > 0.85, "%s: the chewing goes from %.2f to %.2f" % [who, from, _chewing()])
			expect(seconds >= 0.4 and seconds <= 2.05, "%s: the chewing takes %.2f s to change, 0.5-2 s allowed" % [who, seconds])
			if has_problems():
				return done()
	# The part of a trip that is left out.
	await _chewing_at(boxes[0]["at"] + Vector2(0, 5.0))
	core.travel_to("meadow")
	await _settles("a trip from the stable to the meadow", 5.2)
	expect(_chewing() <= NOTHING, "2 s after arriving in the meadow the chewing is still heard")
	core.travel_to("stall")
	await _settles("a trip back to the stable", 5.2)
	expect(_chewing() > 0.5, "back at the stable the chewing is at %.2f" % _chewing())
	# The nearest horse is led away.
	core.select_horse(boxes[0]["id"])
	await _chewing_at(close)
	core.lead_horse_to("paddock")
	await _settles("the horse is led away", 5.2)
	# Another horse is chosen, so the one in the paddock is home again at once.
	var without := await _chewing_at(close)
	core.select_horse(boxes[1]["id"])
	await _settles("another horse is chosen")
	expect(_chewing() > without + 0.05, "the horse is back in its box beside the character, but the chewing stays at %.2f (it was %.2f)" % [_chewing(), without])
	return done()


func t_no_player():
	if not await fresh("7-9"):
		return done()
	var close := await _beside(_boxes()[0]["at"])
	expect(await _chewing_at(close) > 0.85, "beside the horse the chewing is at %.2f" % _chewing())
	var id: String = core.profile()["id"]
	core.pause()
	core.pause_select("switch_player")
	var seconds := await _settles("the player is closed")
	expect(_chewing() <= NOTHING, "on the start screen the chewing is heard (%.2f)" % _chewing())
	expect(seconds >= 0.4, "the player is closed: the chewing is cut off in %.2f s" % seconds)
	core.begin_new_profile()
	await steps(2.2, 0.05)
	expect(_chewing() <= NOTHING, "in the new player's form the chewing is heard (%.2f)" % _chewing())
	close_game()      # the half-made player has no way back to the start screen
	if not await open_game():
		return done()
	await steps(2.2, 0.05)
	expect(_chewing() <= NOTHING, "in a game that has just begun the chewing is heard (%.2f)" % _chewing())
	return done()


func t_parent_volume():
	if not await fresh("7-9"):
		return done()
	var before: Dictionary = core.settings()
	var spot: Vector2 = _boxes()[0]["at"] + Vector2(0, 3.0)
	await _chewing_at(spot)
	var part := _chewing()
	if not expect(part > 0.5, "3 m from the horse the chewing is at %.2f" % part):
		return done()
	for change in [["volume_sfx", 100, 1.0], ["volume_sfx", 50, 0.5], ["volume_sfx", 0, 0.0], ["volume_sfx", 80, 0.8], ["volume_music", 0, 0.8], ["volume_voice", 10, 0.8]]:
		open_settings(core)
		core.set_setting(change[0], change[1])
		core.close_settings()
		await steps(2.2, 0.05)
		expect_near(_loud(_named(CHEWING)), part * change[2], 0.02, "3 m from the horse after setting %s to %d" % [change[0], change[1]])
	open_settings(core)
	for k in ["volume_sfx", "volume_music", "volume_voice"]:
		core.set_setting(k, before[k])
	core.close_settings()
	await step()
	return done()


# ---------------------------------------------------------------- AC-9

func _is_horse(path: String) -> bool:
	return not path.begins_with(VOICE_DIR) and not ["music", "amb", "hoof"].any(func(start): return path.get_file().begins_with(start))


## A neigh ends in real time, while the test steps the game much faster.
func _horse_is_quiet() -> void:
	var from := Time.get_ticks_msec()
	while not _players(_is_horse).is_empty() and Time.get_ticks_msec() - from < 8000:
		await tree().process_frame
	expect(_players(_is_horse).is_empty(), "a sound of the horse does not end")


func _horse_calls(cause: Callable) -> float:
	refill(core)
	await _horse_is_quiet()
	cause.call()
	for i in 100:
		await step(0.05)
		if _loud(_is_horse) > 0.0:
			return _loud(_is_horse)
	fail("the horse is not heard within 5 s")
	return NAN


func t_not_by_distance():
	if not await fresh("7-9"):
		return done()
	var close := await _beside(_boxes()[0]["at"])
	var spots := [close, close + Vector2(0, 8), FAR]
	# The same sign is given again only after a while, so every spot has its own.
	var causes := {"a sign of need": func(i: int): core.debug_set_bar(core.selected_horse(), ["food", "water", "clean"][i], 10.0),
		"joy over a treat": func(i: int): core.feed(["apple", "carrot", "swede"][i])}
	for what in causes:
		var by := {}
		for i in spots.size():
			if not await _stand(spots[i]):
				return done()
			by[spots[i]] = await _horse_calls(causes[what].bind(i))
		if has_problems():
			return done()
		expect(by.values().min() > 0.0 and by.values().max() - by.values().min() <= 0.02 * by.values().max(), "%s: the horse's voice depends on the distance: %s" % [what, by])
	refill(core)
	await _horse_is_quiet()
	# Hooves: led away from the boxes, and ridden 25 to 95 m from them.
	var least := {}
	var most := {}
	var listen_ := func(seconds: float):
		for i in roundi(seconds / 0.05):
			await step(0.05)
			for p in _players(_named("hoof")):
				var file: String = p.stream.resource_path.get_file()
				var now: float = db_to_linear(p.volume_db) * _bus(p.bus)
				least[file] = minf(least.get(file, INF), now)
				most[file] = maxf(most.get(file, 0.0), now)
	core.lead_horse_to("paddock")
	await listen_.call(3.5)
	expect(least.size() >= 2, "led by hand the horse is heard on %s only" % [least.keys()])
	if not await start_ride("pony"):
		return done()
	for part in 10:
		steer(core.ride_state(), "trot")
		await listen_.call(0.5)
	expect(least.size() >= 3, "led and ridden the horse is heard on %s only" % [least.keys()])
	for file in least:
		expect(least[file] > 0.0 and most[file] - least[file] <= 0.02 * most[file], "%s is between %.2f and %.2f loud, depending on the place" % [file, least[file], most[file]])
	return done()
