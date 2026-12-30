extends "res://tests/acceptance/game/suites/test_ui_everywhere.gd"
## FR-004 AC-4 to AC-8 of requirements version 6: the view turns behind the walking character, and the keys mean what is seen on
## the screen. Keys, D-pad and stick are real input events; what is measured is the direction of the active camera and where the
## character goes. Directions are compass degrees: 0 is north, 90 east. "Turned" grows to the right.

const YARD := Vector2(-18, 12)        # free: 27 m east, 21 m south, over 35 m west, 10 m north
const FIELD := Vector2(52, -34)       # free: at least 27 m east, south and west, 40 m north and north-east; in no place
const FASTEST := 120.0                # degrees a second
const EASING := 600.0                 # the speed may change by 10 degrees a second in 1/60 s
const WAYS := {"up": 0.0, "right": 90.0, "down": 180.0, "left": -90.0}
const DEVICES := ["arrows", "WASD", "D-pad", "stick"]
const SPEED := 5.0                    # about; only for messages

var _rate := NAN                      # turning speed of the frame before, or NAN when there is nothing to compare with
var _dt := DT
var _top := 0.0                       # the fastest turning since watch()
var _jolt := 0.0                      # the largest change of speed since watch(), as a part of what is allowed
var _turned := []                     # how far the view has turned since watch(), after every frame


func define() -> void:
	test("FR-004 / AC-4: walking left, right or slanting turns the view behind the character in 1.5 s, gently, the shorter way and not too far", "t_quarter")
	test("FR-004 / AC-4: turning round takes the view behind the character in 2.5 s, always over the same side", "t_round")
	test("FR-004 / AC-5: arrows, WASD, the D-pad and the stick go by what is seen on the screen, also in the middle of a turn, and two keys go between", "t_screen_ways")
	test("FR-004 / AC-6: keys held for 5 s walk straight on while the view turns; a changed key goes by the view of that moment", "t_straight")
	test("FR-004 / AC-6: a stick that drifts up to 20 degrees keeps the way, over 20 degrees it takes a new one by the view of that moment", "t_stick_drift")
	test("FR-004 / AC-7: when the keys are let go in a turn, the view comes to rest within 0.5 s and stays until the next step", "t_let_go")
	test("FR-004 / AC-7: pause, the parent's question and the settings stop a turn within 0.5 s and the view stays", "t_stopped")
	test("FR-004 / AC-7: walking from one place into another does not change the direction of the view", "t_into_places")
	test("FR-004 / AC-8 on screen: a trip by button turns the view gently behind the character, at once after the part left out, and ends to the north", "t_trips")
	test("FR-004 / AC-8: the gate's question and a pause hold the view on the way, and arriving it still ends to the north", "t_trip_stopped")
	test("FR-004 / AC-8: after opening a player, riding and care the view begins at once behind the standing character", "t_begins")


## The next test finds the character in the stall with no key held, also when this one failed.
func end_test() -> Array:
	if is_instance_valid(main) and core != null:
		_free_input()
		if core.screen() == "farm" and not core.rider_state()["mounted"]:
			for to in ["paddock", "stall"]:
				core.travel_to(to)
				for i in 60:
					tick(0.1)
	return super()


# ---------------------------------------------------------------- measuring

func _compass(d: Vector2) -> float:
	return rad_to_deg(atan2(d.x, -d.y))


func _apart(a: float, b: float) -> float:
	return wrapf(a - b, -180.0, 180.0)


## Where the view looks.
func _view() -> float:
	return _compass(flat(-world.camera().global_basis.z))


func _place() -> Vector2:
	return flat(world.player().global_position)


## Where the standing or walking character looks.
func _facing() -> float:
	var b := human_body(world.player(), "the walking character")
	return NAN if b == null else _compass(flat(b.forward()))


func _watch() -> void:
	_rate = NAN
	_top = 0.0
	_jolt = 0.0
	_turned = [0.0]


## One frame of the game, with the speed of the turning view measured. A view may be cut only where cut_ok says so and the
## character itself is suddenly elsewhere (the part of a trip that is left out). Returns whether it was.
func _frame(dt := DT, cut_ok := false) -> bool:
	var view := _view()
	var at := _place()
	await step(dt)
	var by := _apart(_view(), view)
	_turned.append(_turned[-1] + by)
	if cut_ok and _place().distance_to(at) > 2.0:
		_rate = NAN
		return true
	var rate := by / dt
	_top = maxf(_top, absf(rate))
	if not is_nan(_rate):
		_jolt = maxf(_jolt, absf(rate - _rate) / (EASING * maxf(dt, _dt)))
	_rate = rate
	_dt = dt
	return false


func _frames(seconds: float, dt := DT) -> void:
	for i in roundi(seconds / dt):
		await _frame(dt)


## AC-4: up to 120 degrees a second, and the speed changes by up to 10 degrees a second in 1/60 s.
func _gentle(who: String) -> void:
	expect(_top <= FASTEST + 1.0, "%s: the view turns by %.0f° a second, at most 120 allowed" % [who, _top])
	expect(_jolt <= 1.05, "%s: the turning begins or ends with a jerk: its speed changes by %.0f° a second in 1/60 s, at most 10 allowed" % [who, 10.0 * _jolt])


## The character on open ground after a trip, standing, seen from the south.
func _from_north(spot: Vector2) -> bool:
	_free_input()
	var to := "stall" if core.location() != "stall" else "paddock"
	core.travel_to(to)
	_until_location(to)
	await steps(2.2, 0.05)
	return await _put_at(spot) and expect(absf(_view()) < 5.0, "after a trip the view looks to %.0f°, not to the north" % _view())


## The character put elsewhere; the test hook leaves the view as it is.
func _put_at(spot: Vector2) -> bool:
	var view := _view()
	world.debug_place_player(spot)
	await steps(0.6, 0.05)
	return expect(_place().distance_to(spot) < 0.2, "debug_place_player(%s) put the character at %s" % [spot, _place()]) \
		and expect(absf(_apart(_view(), view)) < 1.0, "debug_place_player() turned the view by %.0f°; it must leave the view as it is" % _apart(_view(), view))


func _free_input() -> void:
	for way in WAYS:
		_hold("arrows", way, false)
		_hold("WASD", way, false)
		_hold("D-pad", way, false)
	_push(0.0, 0.0)


func _keys(device: String, ways: Array, down: bool) -> void:
	for w in ways:
		_hold(device, w, down)


## The stick pushed towards deg (0 = up, 90 = right) by amount (0-1).
func _push(deg: float, amount: float) -> void:
	for a in [[JOY_AXIS_LEFT_X, sin(deg_to_rad(deg)) * amount], [JOY_AXIS_LEFT_Y, -cos(deg_to_rad(deg)) * amount]]:
		var e := InputEventJoypadMotion.new()
		e.axis = a[0]
		e.axis_value = a[1]
		Input.parse_input_event(e)
	Input.flush_buffered_events()


## Lets some frames pass and tells the direction the character went, or NAN when it stood.
func _went(frames := 6, dt := DT) -> float:
	var from := _place()
	for i in frames:
		await _frame(dt)
	var gone := _place() - from
	return _compass(gone) if gone.length() > SPEED * dt * frames * 0.3 else NAN


## After the input changed: the character must go towards want (what it was on the screen before the change).
func _goes(want: float, who: String, tolerance := 10.0) -> bool:
	var went := await _went()
	return expect(not is_nan(went) and absf(_apart(went, want)) <= tolerance, "%s: the character %s (at %s)" % [who,
		"stands" if is_nan(went) else "walks to %.0f°, on the screen that way was %.0f°" % [went, wrapf(want, -180.0, 180.0)], _place()])


# ---------------------------------------------------------------- AC-4

## Walks one way until the view is behind, and checks the whole turn. by: how far the way is from the view, to the right; 180 for
## turning round. Returns the side the view turned over: 1 to the right, -1 to the left.
func _turn(device: String, ways: Array, by: float, within: float, dt := DT, hitch := false) -> float:
	var who := "%s %s at %d frames a second%s" % [device, "+".join(PackedStringArray(ways)), roundi(1.0 / dt), ", one frame of 0.2 s" if hitch else ""]
	var from := _view()
	_watch()
	_keys(device, ways, true)
	var went := await _went(roundi(0.1 / dt), dt)
	var t := 0.1
	if not expect(not is_nan(went), "%s: the character stands at %s" % [who, _place()]):
		_keys(device, ways, false)
		return 0.0
	if hitch:
		await _frame(dt)
		await _frame(0.2)
		t += dt + 0.2
	while t < within - 0.001:
		await _frame(dt)
		t += dt
	var off := absf(_apart(_view(), went))
	expect(off <= 10.0, "%s: after %.1f s of walking to %.0f° the view looks %.0f° past it, at most 10 allowed" % [who, within, went, off])
	await _frames(0.6, dt)
	var cam := _place() - flat(world.camera().global_position)
	# With a tree behind the character the camera comes close or looks from above; then only the direction counts (measured already).
	expect(cam.length() < 9.0 and (cam.length() < 2.0 or absf(_apart(_compass(cam), went)) < 15.0), "%s: the camera is not behind the character: %.1f m away, %.0f° aside" % [
		who, cam.length(), _apart(_compass(cam), went)])
	_gentle(who)
	var side := signf(_turned[-1]) if absf(by) > 179.0 else signf(by)
	var whole := absf(_apart(went, from))
	var most := 0.0
	var back := 0.0
	for x in _turned:
		most = maxf(most, x * side)
		back = maxf(back, most - x * side)
	expect(back <= 2.0, "%s: the view turns %.0f° to the other side on the way" % [who, back])
	expect(most <= whole + 2.0, "%s: the view goes %.0f° too far" % [who, most - whole])
	_keys(device, ways, false)
	await _frames(0.6, dt)
	return side


func t_quarter():
	if not await fresh("7-9"):
		return done()
	for case in [["arrows", ["right"], 90.0], ["WASD", ["left"], -90.0], ["D-pad", ["right"], 90.0], ["stick", ["left"], -90.0],
			["arrows", ["up", "right"], 45.0], ["WASD", ["down", "left"], -135.0]]:
		if not await _from_north(YARD):
			return done()
		await _turn(case[0], case[1], case[2], 1.5 if absf(case[2]) <= 90.0 else 2.5)
	# The same on a slower computer, and with one frame that takes long.
	for how in [[1.0 / 30.0, false], [DT, true]]:
		if not await _from_north(YARD):
			return done()
		await _turn("arrows", ["right"], 90.0, 1.5, how[0], how[1])
	# Straight ahead there is nothing to turn.
	if not await _from_north(YARD + Vector2(0, 12)):
		return done()
	_watch()
	_hold("arrows", "up", true)
	await _frames(2.0)
	_hold("arrows", "up", false)
	expect(_turned.map(func(x): return absf(x)).max() <= 2.0, "walking straight ahead turns the view by %.0f°" % _turned.map(func(x): return absf(x)).max())
	return done()


func t_round():
	if not await fresh("7-9") or not await _from_north(YARD):
		return done()
	var sides := {}
	# Round to the south and back to the north; from the east and from the west; from a slanting direction.
	var walks := [["", 0.0], ["right", 90.0], ["left", -90.0], ["slant", 45.0]]
	for w in walks:
		if w[0] != "":
			if not await _from_north(YARD):
				return done()
			await _turn("stick" if w[0] == "right" else "WASD", ["up", "right"] if w[0] == "slant" else [w[0]], w[1], 1.5)
			if not await _put_at(YARD if w[0] != "slant" else YARD + Vector2(0, 6)):
				return done()
		for device in ["arrows", "D-pad"]:
			var from := _view()
			var side := await _turn(device, ["down"], 180.0, 2.5, DT if device == "arrows" else 1.0 / 30.0)
			if has_problems():
				return done()
			sides["from %.0f° with %s" % [from, device]] = "right" if side > 0.0 else "left"
	# From uneven directions too: there a rounding error decides between left and right when nothing else does.
	for i in 14:
		_hold("arrows", "right", true)
		await _frames(0.15 + 0.07 * i)
		_hold("arrows", "right", false)
		await _frames(0.6)
		if not await _put_at(FIELD):
			return done()
		var from := _view()
		var side := await _turn(DEVICES[i % 4], ["down"], 180.0, 2.5)
		if has_problems():
			return done()
		sides["%d: from %.1f° with %s" % [i, from, DEVICES[i % 4]]] = "right" if side > 0.0 else "left"
	expect(sides.size() == 22 and (sides.values().count("right") == 22 or sides.values().count("left") == 22), "turning round goes over different sides: %s" % [sides])
	return done()


# ---------------------------------------------------------------- AC-5 and AC-6

func t_screen_ways():
	if not await fresh("7-9") or not await _from_north(YARD):
		return done()
	var turning := 0
	for device in DEVICES:
		for ways in [["left"], ["right"], ["up"], ["down"], ["up", "left"], ["down", "right"]]:
			if not await _put_at(YARD):
				return done()
			# Half-way through a turn the keys are pressed anew.
			_watch()
			_hold(device, "right", true)
			await _frames(0.5)
			_hold(device, "right", false)
			await _frame()
			turning += int(absf(_rate) > 5.0)
			var view := _view()
			_keys(device, ways, true)
			var want: float = WAYS[ways[0]] if ways.size() == 1 else {"up": -45.0, "down": 135.0}[ways[0]]
			await _goes(view + want, "%s, %s in the middle of a turn" % [device, "+".join(PackedStringArray(ways))])
			_keys(device, ways, false)
			await _frames(0.6)
	expect(turning == DEVICES.size() * 6, "the view turned only %d of %d times when the second key was pressed, so nothing was tried in the middle of a turn" % [turning, DEVICES.size() * 6])
	return done()


func t_straight():
	if not await fresh("7-9"):
		return done()
	for case in [["arrows", ["right"], 90.0], ["WASD", ["left"], -90.0], ["D-pad", ["down"], 180.0], ["arrows", ["up", "right"], 45.0], ["stick", ["left"], -90.0]]:
		var who := "%s, %s held" % [case[0], "+".join(PackedStringArray(case[1]))]
		if not await _from_north(FIELD):
			return done()
		_watch()
		var view := _view()
		_keys(case[0], case[1], true)
		var first := await _went(6, 1.0 / 30.0)
		if not expect(not is_nan(first) and absf(_apart(first, view + case[2])) <= 10.0, "%s: the character walks to %.0f°" % [who, first]):
			return done()
		var worst := 0.0
		for i in 24:      # 4.8 s more
			var now := await _went(6, 1.0 / 30.0)
			worst = maxf(worst, 180.0 if is_nan(now) else absf(_apart(now, first)))
		_keys(case[0], case[1], false)
		expect(worst <= 2.0, "%s for 5 s: the way changes by %.0f° (now at %s)" % [who, worst, _place()])
		expect(absf(_apart(_view(), view)) >= absf(case[2]) - 10.0, "%s for 5 s: the view turned only by %.0f°" % [who, _apart(_view(), view)])
	# Another key pressed besides the first one, and one of two let go.
	if not await _from_north(FIELD):
		return done()
	_watch()
	_hold("arrows", "right", true)
	await _frames(0.6)
	for change in [["up", true, 45.0, "up pressed besides right"], ["right", false, 0.0, "right let go, up still held"], ["left", true, -45.0, "left pressed besides up"], ["up", false, -90.0, "up let go, left still held"]]:
		var view := _view()
		_hold("arrows", change[0], change[1])
		await _goes(view + change[2], change[3])
		var way := await _went()
		await _frames(0.4)
		var later := await _went()
		expect(absf(_apart(way, later)) <= 2.0, "%s: then the way changes by %.0f°" % [change[3], _apart(later, way)])
	_free_input()
	return done()


func t_stick_drift():
	if not await fresh("7-9") or not await _from_north(FIELD):
		return done()
	_watch()
	var view := _view()
	_push(90.0, 1.0)
	if not await _goes(view + 90.0, "the stick to the right"):
		return done()
	var way := await _went()
	await _frames(0.3)
	# The view has turned by now, so a new way would be far from the old one.
	for drift in [[107.0, 1.0], [73.0, 1.0], [90.0, 0.7], [108.0, 0.8], [90.0, 1.0]]:
		_push(drift[0], drift[1])
		var now := await _went(12)
		expect(not is_nan(now) and absf(_apart(now, way)) <= 2.0, "the stick drifts by %.0f° and is pushed by %.0f %%: the way changes by %.0f°" % [drift[0] - 90.0, 100.0 * drift[1], _apart(now, way)])
	if has_problems():
		_free_input()
		return done()
	expect(absf(_apart(_view(), view)) > 60.0, "the view did not turn while the stick was held")
	for turn in [[114.0, true], [131.0, false], [138.0, true], [90.0, true]]:      # each compared with where the last way was taken
		view = _view()
		_push(turn[0], 1.0)
		var now := await _went()
		var who := "the stick turned to %.0f°" % turn[0]
		if turn[1]:
			expect(not is_nan(now) and absf(_apart(now, view + turn[0])) <= 10.0, "%s, over 20° from where the way was taken: the character walks to %.0f°, on the screen it is %.0f°" % [who, now, wrapf(view + turn[0], -180.0, 180.0)])
		else:
			expect(absf(_apart(now, way)) <= 2.0, "%s, under 20° from where the way was taken: the way changes by %.0f°" % [who, _apart(now, way)])
		way = now
		await _frames(0.3)
	_free_input()
	return done()


# ---------------------------------------------------------------- AC-7

## The view must be at rest within 0.5 s and stay so. Called right after the turn was stopped.
func _comes_to_rest(who: String) -> void:
	await _frames(0.5)
	var rest := _view()
	var worst := 0.0
	for i in 90:
		await _frame()
		worst = maxf(worst, absf(_apart(_view(), rest)))
	expect(worst <= 0.2, "%s: half a second later the view goes on turning, by %.1f°" % [who, worst])
	_gentle(who)


func t_let_go():
	if not await fresh("7-9"):
		return done()
	for case in [["arrows", "right", 0.3], ["stick", "right", 0.6], ["D-pad", "left", 0.45], ["WASD", "down", 0.4], ["arrows", "down", 1.0]]:
		var who := "%s %s let go after %.1f s" % case
		if not await _from_north(YARD):
			return done()
		_watch()
		_hold(case[0], case[1], true)
		await _frames(case[2])
		expect(absf(_rate) > 10.0, "%s: the view was not turning (%.0f° a second), so there is nothing to stop" % [who, _rate])
		_hold(case[0], case[1], false)
		await _comes_to_rest(who)
		# The next step goes by the view as it stands, and straight ahead leaves it so.
		var view := _view()
		_hold(case[0], "up", true)
		await _goes(view, who + ", then up")
		await _frames(0.3)
		expect(absf(_apart(_view(), view)) <= 2.0, "%s, then up: the view turns by %.0f°" % [who, _apart(_view(), view)])
		_hold(case[0], "up", false)
		await _frames(0.6)
		if has_problems():
			return done()
	return done()


func t_stopped():
	if not await fresh("7-9"):
		return done()
	for what in ["pause", "the parent's question", "settings"]:
		for held in [true, false]:      # the key is still held while the game stands, or let go at the same moment
			var who := "%s, the key %s" % [what, "still held" if held else "let go"]
			if not await _from_north(YARD):
				return done()
			_watch()
			_hold("arrows", "right", true)
			await _frames(0.5)
			expect(absf(_rate) > 10.0, "%s: the view was not turning (%.0f° a second)" % [who, _rate])
			match what:
				"pause":
					key(KEY_ESCAPE, true)
					key(KEY_ESCAPE, false)
				"settings":
					open_settings(core)
				_:
					core.open_parent_gate()
			if not held:
				_hold("arrows", "right", false)
			var at := _place()
			if not expect(core.screen() in ["pause", "parent_gate", "settings"], "%s: the screen is %s" % [who, core.screen()]):
				return done()
			await _comes_to_rest(who)
			expect(_place().distance_to(at) < 0.2, "%s: the character walks on" % who)
			_free_input()
			var view := _view()
			match core.screen():
				"pause":
					core.pause_select("continue")
				"settings":
					core.close_settings()
				_:
					core.answer_parent_gate("1")      # a wrong answer goes back to the farm
			expect_eq(core.screen(), "farm", "%s: the screen afterwards" % who)
			await _frames(1.0)
			expect(absf(_apart(_view(), view)) <= 0.2, "%s: afterwards the view turns by %.1f° though the character stands" % [who, _apart(_view(), view)])
			if has_problems():
				return done()
	return done()


func t_into_places():
	if not await fresh("7-9"):
		return done()
	# Straight into a place, with a view that has already turned: [place, from, key, seconds].
	for case in [["stall", Vector2(0, 7.5), "left", 3.4], ["meadow", Vector2(52, -60), "left", 3.8]]:
		if not await _from_north(case[1]):
			return done()
		if core.location() == case[0] and not await _elsewhere(case[0], case[1]):
			return done()
		_watch()
		_hold("arrows", case[2], true)
		var way := await _went()
		var before := core.location() as String
		var entered := -1.0
		var worst := 0.0
		for i in roundi(case[3] / DT):
			await _frame()
			if entered < 0.0 and core.location() == case[0]:
				entered = i * DT
			if i * DT > 1.5:
				worst = maxf(worst, absf(_apart(_view(), way)))
		_hold("arrows", case[2], false)
		await _frames(0.6)
		var rest := _view()
		await _frames(0.5)
		var who := "from %s into the %s" % [before if before != "" else "the yard", case[0]]
		if not expect(entered > 1.5 and entered < case[3] - 0.4, "%s: the character came in after %.1f s, so nothing was tried" % [who, entered]):
			return done()
		expect(worst <= 10.0, "%s: the view leaves the way by %.0f°" % [who, worst])
		expect(absf(_apart(rest, way)) <= 10.0 and absf(_apart(_view(), rest)) <= 0.2, "%s: standing there the view looks to %.0f° and not where the character went, %.0f°" % [who, _view(), way])
		_gentle(who)
	# Through a gate in the middle of a turn, from the west to the north.
	for case in [["paddock", Vector2(0, 9)], ["arena", Vector2(30, 18)]]:
		if not await _from_north(YARD):
			return done()
		if core.location() == case[0] and not await _elsewhere(case[0], YARD):
			return done()
		_hold("arrows", "left", true)
		await _frames(2.0)
		_hold("arrows", "left", false)
		await _frames(0.6)
		if not await _put_at(case[1]):
			return done()
		_watch()
		_hold("arrows", "right", true)
		var way := await _went()
		var turning := -1.0
		for i in 84:
			await _frame()
			if turning < 0.0 and core.location() == case[0]:
				turning = absf(_rate)
		_hold("arrows", "right", false)
		var who := "through the gate of the %s in a turn" % case[0]
		expect(turning > 10.0, "%s: the character came in with the view turning by %.0f° a second, so nothing was tried" % [who, turning])
		expect(absf(_apart(_view(), way)) <= 10.0, "%s: after 1.5 s the view is %.0f° from the way" % [who, absf(_apart(_view(), way))])
		await _frames(0.6)
		_gentle(who)
	return done()


## The logic's place is another one than `place`, the character stands at spot and the view looks north.
func _elsewhere(place: String, spot: Vector2) -> bool:
	var to := "stall" if place != "stall" else "paddock"
	core.travel_to(to)
	_until_location(to)
	await steps(2.2, 0.05)
	return await _put_at(spot)


# ---------------------------------------------------------------- AC-8

func _is_north(who: String) -> void:
	expect(absf(_view()) <= 3.0, "%s: 2 s after arriving the view looks to %.0f°, not to the north" % [who, _view()])
	expect(absf(_apart(_facing(), _view())) <= 5.0, "%s: 2 s after arriving the character looks to %.0f° and the view to %.0f°" % [who, _facing(), _view()])
	var cam := _place() - flat(world.camera().global_position)
	expect(cam.length() < 9.0 and absf(_apart(_compass(cam), _view())) < 5.0, "%s: the camera is not behind the character" % who)


## Follows a trip that has begun to 2 s after its end.
func _follow(who: String, to: String) -> void:
	_watch()
	var begin := _view()
	var from := _place()
	var first := NAN
	var cuts := 0
	var frames := 0
	while not core.travel_state().is_empty() and frames < 3600:
		frames += 1
		var before := absf(_turned[-1])
		var cut := await _frame(DT, true)
		if is_nan(first) and _place().distance_to(from) > 0.5:
			first = _compass(_place() - from)
		if not cut:
			continue
		cuts += 1
		if absf(_apart(first, begin)) > 90.0:
			expect(before >= 45.0, "%s: the character walked off to %.0f° and the view turned only by %.0f° before the part that is left out" % [who, first, before])
		var view := _view()
		var way := await _went(3)
		expect(absf(_apart(view, way)) <= 10.0, "%s: right after the part that is left out the view looks to %.0f°, the character walks to %.0f°" % [who, view, way])
	expect(cuts <= 1, "%s: the character is suddenly elsewhere %d times" % [who, cuts])
	expect_eq(core.location(), to, "%s: the place" % who)
	await _frames(2.0)
	_is_north(who)
	_gentle(who)


func t_trips():
	if not await fresh("5-6"):
		return done()
	# The start screen is really shown once in between, so the menu is the one of this player.
	var id: String = core.profile()["id"]
	core.pause()
	core.pause_select("switch_player")
	await step(0.05)
	core.select_profile(id)
	await steps(0.3, 0.05)
	for to in ["meadow", "stall"]:
		if not await press_button(core.text("place." + to), "Kuhu lähme"):
			return done()
		await _follow("by button to %s" % to, to)
	for to in ["arena", "paddock"]:
		core.travel_to(to)
		await _follow("to %s" % to, to)
	# Set off in the middle of walking, with a view to the west.
	if not await _from_north(YARD):
		return done()
	_hold("arrows", "left", true)
	await _frames(1.6)
	_hold("arrows", "left", false)
	core.travel_to("meadow")
	await _follow("from open ground to meadow", "meadow")
	# Leading the horse by hand, by button and from where the character stands.
	if not await fresh("7-9"):
		return done()
	if not await press_button(core.text("act.lead.paddock"), "stall"):
		return done()
	await _follow("leading the horse to paddock", "paddock")
	core.lead_horse_to("stall")
	await _follow("leading the horse to stall", "stall")
	return done()


func t_trip_stopped():
	if not await fresh("7-9"):
		return done()
	for wait in [0.6, 2.0]:      # before and after the part that is left out
		var to := "paddock" if core.location() != "paddock" else "stall"
		var who := "a pause %.1f s after setting off to %s" % [wait, to]
		core.travel_to(to)
		_watch()
		for i in roundi(wait / DT):
			await _frame(DT, true)
		core.pause()
		await _comes_to_rest(who)
		core.pause_select("continue")
		_watch()
		while not core.travel_state().is_empty():
			await _frame(DT, true)
		await _frames(2.0)
		_is_north(who)
		_gentle(who)
	# The question of the gate comes while the view still turns to the north.
	core.lead_horse_to("stall")
	_until_location("stall")
	core.lead_horse_to("paddock")
	while not core.travel_state().is_empty():
		await _frame(DT, true)
	_watch()
	core.lead_horse_to("arena")
	if not expect_eq(core.screen(), "gate", "leading the horse out of the paddock"):
		return done()
	await _comes_to_rest("the question of the gate")
	solve(core)
	await steps(2.0)
	expect_eq(core.location(), "arena", "after the right answer")
	_is_north("after the gate")
	return done()


## The very next frame the view stands behind the character, and nothing flies afterwards.
func _begins(who: String) -> void:
	await step()
	var view := _view()
	var at: Vector3 = world.camera().global_position
	var looks := _facing()
	var cam := _place() - flat(at)
	expect(absf(_apart(view, looks)) <= 3.0, "%s: the character looks to %.0f° and the view to %.0f°" % [who, looks, view])
	expect(cam.length() > 1.0 and cam.length() < 9.0 and absf(_apart(_compass(cam), looks)) < 5.0, "%s: the camera is not behind the character: %.1f m away, %.0f° aside" % [who, cam.length(), _apart(_compass(cam), looks)])
	await steps(1.0)
	expect(absf(_apart(_view(), view)) <= 1.0 and world.camera().global_position.distance_to(at) < 0.5, "%s: the view flies: in a second it turns by %.0f° and moves by %.1f m" % [
		who, _apart(_view(), view), world.camera().global_position.distance_to(at)])


func t_begins():
	# Opening a player, after the same one walked west with the view behind.
	if not await fresh("7-9") or not await _from_north(YARD):
		return done()
	_hold("arrows", "left", true)
	await _frames(1.8)
	_hold("arrows", "left", false)
	await _frames(0.6)
	var id: String = core.profile()["id"]
	core.pause()
	core.pause_select("switch_player")
	await steps(0.5, 0.05)
	if not expect(core.select_profile(id), "the player does not open"):
		return done()
	await _begins("opening a player")
	# Riding, far from where the horse was mounted and turned another way.
	if not await start_ride("pony"):
		return done()
	for i in 240:
		steer(core.ride_state())
		await step(0.05)
		if float(core.ride_state()["progress"]) > 0.6:
			break
	end_ride_via_pause(core)
	await step()
	core.dismount()
	await _begins("after riding")
	# Care: first the groomed horse is looked at, then the view is cut to the character. A flight would take many frames.
	_to_stall()
	await steps(2.2, 0.05)
	expect(core.begin_care("brush"), "brushing refused")
	await steps(0.3, 0.05)
	for i in 300:
		if core.care_stroke(true) >= 1.0:
			break
	var moving := 0
	for i in 300:
		var view := _view()
		var at: Vector3 = world.camera().global_position
		await step()
		moving += int(absf(_apart(_view(), view)) > 0.3 or world.camera().global_position.distance_to(at) > 0.1)
	expect(moving <= 1, "after care the view flies for %d frames instead of being behind the character at once" % moving)
	await _begins("after care")
	return done()
