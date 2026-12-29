extends "res://tests/acceptance/game/suites/test_ui_everywhere.gd"
## FR-038: the page "Juhtimine" shows what the game is played with. The keys are read from the page itself, and each one is then
## pressed in its situation. README, "The controls page", says how a row is built.

const ROWS := ["walk", "ride", "jump", "menu", "press", "care", "skip", "pause"]
## Named by a text key. A longer one comes before one that is a part of it.
const NAMED := {"CLICK": "key.click", "ARROWS": "key.arrows", "SPACE": "key.space", "MOUSE": "key.mouse", "STICK": "pad.stick", "DPAD": "pad.dpad", "START": "pad.menu"}
const WANTED := {"walk": ["ARROWS", "WASD", "STICK", "DPAD"], "ride": ["ARROWS", "WASD", "STICK", "DPAD"], "jump": ["SPACE", "A"], "menu": ["TAB", "Y"],
	"press": ["CLICK", "ARROWS", "ENTER", "DPAD", "A"], "care": ["MOUSE", "SPACE", "A"], "skip": ["E", "X"], "pause": ["ESC", "START"]}
## What works too and may stand there.
const ALSO := {"menu": ["B"], "press": ["SPACE"]}
const YARD := Vector2(-18, 12)

static var _keys := {}      # row -> what the page names, read once


func define() -> void:
	test("FR-038 / AC-1 on screen: Juhtimine opens from the start screen, the pause and the pause of a ride with mouse, keyboard and gamepad, without the parent's gate, and leads back", "t_open")
	test("FR-038 / AC-1: while the page is open the game stands still: bars, play time, the ride and the horse", "t_still")
	test("FR-038 / AC-2 and AC-4 on screen: every action has a picture, a name and its keys, and everything fits without scrolling in every letter case", "t_page")
	test("FR-038 / AC-3 on screen: every key and gamepad button named on the page does what the page says", "t_keys")
	test("FR-038 / AC-4 on screen: with read-aloud on the page reads all its actions by itself, with read-aloud off none", "t_aloud")


# ---------------------------------------------------------------- opening and leaving

## Presses the button Juhtimine with a device.
func _open_with(device: String, where: String) -> bool:
	var name: String = core.text("controls.title")
	if device == "mouse":
		if not await press_button(name, where):
			return false
	elif not await _choose(device, name, where):
		return false
	return expect_eq(core.screen(), "controls", "%s, %s: the screen after Juhtimine" % [where, device])


## Leaves the page: Tagasi clicked, Esc, gamepad B, or Tagasi with the focus.
func _leave_with(how: String) -> void:
	match how:
		"Tagasi":
			await press_button(core.text("common.back"), "controls")
		"Esc":
			await press_key(KEY_ESCAPE)
		"B":
			pad(JOY_BUTTON_B, true)
			pad(JOY_BUTTON_B, false)
			await step(0.02)
		_:
			await _choose("keyboard", core.text("common.back"), "controls")
	await step(0.05)


func t_open():
	if not await fresh("5-6") or not _offers("open_controls"):
		return done()
	for where in ["start", "pause", "pause in a ride"]:
		if where == "pause in a ride":
			if not await fresh("5-6") or not await start_ride("pony"):
				return done()
			core.pause()
		elif where == "pause":
			if not await fresh("5-6"):
				return done()
			core.pause()
		else:
			core.pause()
			core.pause_select("switch_player")
		await steps(0.1, 0.05)
		var from: String = core.screen()
		for ways in [["mouse", "Tagasi"], ["keyboard", "Esc"], ["gamepad", "B"], ["keyboard", "Tagasi with Enter"]]:
			if not await _open_with(ways[0], where):
				return done()
			expect(reads(core.text("controls.walk")), "%s: the page shows %s" % [where, words()])
			await _leave_with(ways[1])
			if not expect_eq(core.screen(), from, "%s: the screen after %s on the page" % [where, ways[1]]):
				return done()
		if where == "pause in a ride":
			core.pause_select("continue")
			expect(core.ride_state()["on_course"], "the ride is over after looking at the page")
	return done()


func t_still():
	if not await fresh("5-6") or not _offers("open_controls") or not await start_ride("pony"):
		return done()
	await steps(1.0, 0.05)
	core.pause()
	if not expect(core.open_controls(), "the page does not open"):
		return done()
	await step(0.05)
	var look := func() -> Array:
		return [core.bars(), core.math_progress()["stage_play_time"], core.ride_state(), world.horse_node(core.selected_horse()).global_position]
	var before: Array = look.call().duplicate(true)
	await steps(5.0, 0.1)
	expect_eq(look.call(), before, "bars, play time, ride and place of the horse after 5 s on the page")
	expect_eq(core.screen(), "controls", "the screen after 5 s")
	core.close_controls()
	expect_eq(core.screen(), "pause", "the screen after the page")
	core.pause_select("continue")
	await steps(1.0, 0.05)
	expect(look.call() != before, "the ride does not go on after the page")
	return done()


# ---------------------------------------------------------------- the page

## The part of the page that belongs to one action: the largest container around its name that holds no other action's name.
func _row(id: String) -> Control:
	var names := ROWS.map(func(r): return norm(core.text("controls." + r)))
	var mine: String = norm(core.text("controls." + id))
	var labels: Array = ui.menu_panel().find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree() and names.has(text_of(l)))
	var own: Array = labels.filter(func(l): return text_of(l) == mine)
	if not expect(own.size() == 1, "%d texts \"%s\" on the page, which shows %s" % [own.size(), mine, words()]):
		return null
	var c: Control = own[0]
	while c.get_parent() is Control and c != ui.menu_panel():
		var around: Control = c.get_parent()
		if around == ui.menu_panel() or labels.any(func(l): return text_of(l) != mine and around.is_ancestor_of(l)):
			break
		c = around
	return c


## What a row names, in the words of WANTED.
func _named_in(row: Control, id: String) -> Array:
	var mine: String = norm(core.text("controls." + id))
	var s := " "
	for l in row.find_children("*", "Label", true, false):
		if l.is_visible_in_tree() and text_of(l) != mine:
			s += text_of(l).to_upper() + " | "
	var out := []
	for n in NAMED:
		var word: String = norm(core.text(NAMED[n])).to_upper()
		if s.contains(word):
			out.append(n)
			s = s.replace(word, " ")
	var one := RegEx.create_from_string("(?<![\\p{L}\\d])([A-Z]|F\\d+|WASD|TAB|ESC|ENTER|SHIFT|CTRL|ALT|DEL|DELETE|INSERT|HOME|END|BACKSPACE|LB|RB|LT|RT)(?![\\p{L}\\d])")
	for m in one.search_all(s):
		if not out.has(m.get_string(1)):
			out.append(m.get_string(1))
	if ["W", "A", "S", "D"].all(func(k): return out.has(k)):
		out = out.filter(func(k): return not k in ["W", "A", "S", "D"]) + ["WASD"]
	return out


func t_page():
	if not await open_game() or not _offers("open_controls"):
		return done()
	for letters in ["lower", "upper", "cursive"]:
		var id := await guest("Anu", {"letter_case": letters}, "7-9")
		core.pause()
		core.open_controls()
		await steps(0.1, 0.05)
		for r in ROWS:
			var row := _row(r)
			if row == null:
				continue
			var who := "%s, %s" % [core.text("controls." + r), letters]
			expect(row.find_children("*", "Control", true, false).any(func(c): return c.is_visible_in_tree() and own_picture(c) != null and c.size.x >= 40.0 and c.size.y >= 40.0),
				"%s: no picture of at least 40 pixels" % who)
			var got := _named_in(row, r)
			var missing: Array = WANTED[r].filter(func(k): return not got.has(k))
			var strange := got.filter(func(k): return not WANTED[r].has(k) and not ALSO.get(r, []).has(k))
			expect(missing.is_empty(), "%s: not named are %s; the page names %s" % [who, missing, got])
			expect(strange.is_empty(), "%s: %s have nothing to do with it" % [who, strange])
			if letters == "lower":
				_keys[r] = got
		expect(Rect2(Vector2.ZERO, SCREEN).encloses(ui.menu_panel().get_global_rect()), "%s: the page leaves the screen" % letters)
		var hidden: Array = ui.menu_panel().find_children("*", "Control", true, false).filter(func(c): return c.is_visible_in_tree() and (text_of(c) != "" or own_picture(c) != null) and not in_view(c))
		expect(hidden.is_empty(), "%s: not to be seen without scrolling: %s" % [letters, hidden.map(func(c): return text_of(c) if text_of(c) != "" else "a picture")])
		core.close_controls()
		await remove_guest(id)
	return done()


# ---------------------------------------------------------------- the keys do what the page says

const DEVICE := {"ARROWS": "arrows", "WASD": "WASD", "STICK": "stick", "DPAD": "D-pad"}
const CODES := {"SPACE": KEY_SPACE, "TAB": KEY_TAB, "ENTER": KEY_ENTER, "ESC": KEY_ESCAPE, "E": KEY_E}
const PADS := {"A": JOY_BUTTON_A, "B": JOY_BUTTON_B, "X": JOY_BUTTON_X, "Y": JOY_BUTTON_Y, "START": JOY_BUTTON_START}


## One press of a key or button by the name it has on the page.
func _tap(k: String) -> void:
	if CODES.has(k):
		await press_key(CODES[k], "e".unicode_at(0) if k == "E" else 0)
	else:
		pad(PADS[k], true)
		pad(PADS[k], false)
		await step(0.02)
	await step(0.02)


func _walk_with(k: String) -> bool:
	world.debug_place_player(YARD)
	await steps(0.1, 0.05)
	var from := flat(world.player().global_position)
	_hold(DEVICE[k], "right", true)
	await steps(0.5, 0.05)
	_hold(DEVICE[k], "right", false)
	await step(0.05)
	return flat(world.player().global_position).distance_to(from) > 0.5


func _ride_with(k: String) -> bool:
	var press := func(way: String, down: bool):
		for e in _events_of(DEVICE[k], way, down):
			send(e)
	var gaits := []
	for way in ["up", "up", "down"]:
		press.call(way, true)
		press.call(way, false)
		await step(0.02)
		gaits.append(core.ride_state()["gait"])
	var from: float = core.ride_state()["heading"]
	press.call("right", true)
	await steps(0.2, 0.05)
	press.call("right", false)
	var turned := wrapf(float(core.ride_state()["heading"]) - from, -180.0, 180.0)
	press.call("down", true)
	press.call("down", false)
	await step(0.02)
	return gaits == ["walk", "trot", "walk"] and turned > 1.0 and core.ride_state()["gait"] == "halt"


## Jumps the next obstacle of a ride that goes on by itself (ages 5-6).
func _jump_with(k: String) -> bool:
	var next: int = core.ride_state()["obstacles_cleared"]
	var faults: int = core.ride_state()["faults"]
	for i in 2000:
		if float(core.ride_state()["takeoff_in"]) <= 0.0:
			break
		tick(0.02)
	await _tap(k)
	for i in 200:
		if core.ride_state()["obstacles_cleared"] > next:
			break
		tick(0.02)
	return core.ride_state()["obstacles_cleared"] == next + 1 and core.ride_state()["faults"] == faults


func _menu_with(k: String) -> bool:
	tree().root.gui_release_focus()
	await _tap("TAB" if k == "B" else k)
	var inside := _focus() != null
	await _tap(k)
	return inside and _focus() == null and await _walk_with("ARROWS")


func _press_with(k: String) -> bool:
	var before: String = core.selected_horse()
	if k == "CLICK":
		await press_button(core.text("stall.switch_horse"), "stall")
	elif k == "SPACE":
		named("stall.switch_horse")[0].grab_focus()
		await _tap(k)
	else:
		await _choose("keyboard" if k in ["ARROWS", "ENTER"] else "gamepad", core.text("stall.switch_horse"), "stall")
	tree().root.gui_release_focus()
	return core.selected_horse() != before


func _care_with(k: String) -> bool:
	core.begin_care("brush")
	core.skip_explanation()
	await steps(0.1, 0.05)
	var before := _percent_shown()
	for i in 6:
		if k == "MOUSE":
			var over: Vector2 = world.camera().unproject_position(horse_body().bone("Torso"))
			mouse_to(over + Vector2(40 if i % 2 == 0 else -40, 0), Vector2(80 if i % 2 == 0 else -80, 0))
			await step(0.02)
		else:
			await _tap(k)
	var more: bool = core.care_action() == "" or _percent_shown() > before
	core.travel_to("stall")
	await steps(0.2, 0.05)
	return more


func _skip_with(k: String) -> bool:
	await remove_guest(core.profile()["id"])
	await guest("Anu", {}, "7-9")      # only a new player gets the first explanation
	if not await _first_time("care"):
		return false
	await _tap(k)
	var gone: bool = not core.speaking().has("explain.care") and named("common.next").is_empty()
	core.skip_explanation()
	core.travel_to("stall")
	await steps(0.2, 0.05)
	return gone


func _pause_with(k: String) -> bool:
	await _tap(k)
	var stopped: bool = core.screen() == "pause"
	await _tap(k)
	return stopped and core.screen() == "farm"


func t_keys():
	if not await open_game() or not _offers("open_controls"):
		return done()
	if _keys.size() < ROWS.size():
		await t_page()
		if has_problems():
			return done()
	await guest("Anu", {}, "7-9")
	for r in ["walk", "menu", "press", "care", "pause", "skip"]:
		for k in _keys[r]:
			await steps(0.1, 0.05)
			var works := false
			match r:
				"walk": works = await _walk_with(k)
				"menu": works = await _menu_with(k)
				"press": works = await _press_with(k)
				"care": works = await _care_with(k)
				"pause": works = await _pause_with(k)
				"skip": works = await _skip_with(k)
			expect(works, "\"%s\": %s does not do it" % [core.text("controls." + r), k])
	await remove_guest(core.profile()["id"])
	if await fresh("7-9") and await start_ride("pony"):
		for k in _keys["ride"]:
			expect(await _ride_with(k), "\"%s\": %s does not do it" % [core.text("controls.ride"), k])
	if await fresh("5-6") and await start_ride("pony"):
		core.skip_explanation()
		for k in _keys["jump"]:
			expect(await _jump_with(k), "\"%s\": %s does not do it" % [core.text("controls.jump"), k])
	return done()


# ---------------------------------------------------------------- read aloud

func t_aloud():
	if not await open_game() or not _offers("open_controls"):
		return done()
	for on in [true, false]:
		var id := await guest("Anu", {"read_aloud": on}, "5-6")
		core.pause()
		await step(0.05)
		await hush()
		core.open_controls()
		var said := await listen(120.0, 2.0)
		if on:
			var silent := ROWS.filter(func(r): return not said.has("controls." + r))
			expect(silent.is_empty(), "not read by itself: %s; heard is %s" % [silent, said])
		else:
			expect(said.is_empty(), "read-aloud is off, but %s is read" % [said])
		core.close_controls()
		await remove_guest(id)
	return done()
