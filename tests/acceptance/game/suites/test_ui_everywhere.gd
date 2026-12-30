extends "res://tests/acceptance/game/ui_suite.gd"
## What must hold on every screen and with every input device (approval of iteration 7, item 4): letters (FR-003), names and
## messages read aloud (FR-019), menus by mouse, keyboard or gamepad alone (NFR-003), skipping the first explanations
## (FR-018 AC-3), the focus after a panel (item 6) and the time read aloud (item 7). _everywhere() goes through all screens.

const STICK := {"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0], "up": [JOY_AXIS_LEFT_Y, -1.0], "down": [JOY_AXIS_LEFT_Y, 1.0]}
const DPAD := {"left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT, "up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN}
const ARROWS := {"left": KEY_LEFT, "right": KEY_RIGHT, "up": KEY_UP, "down": KEY_DOWN}
const WASD := {"left": KEY_A, "right": KEY_D, "up": KEY_W, "down": KEY_S}
const SIDES := {"left": SIDE_LEFT, "right": SIDE_RIGHT, "up": SIDE_TOP, "down": SIDE_BOTTOM}
const PAD_NAMES := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB"}
const TOPICS := ["care", "gate", "helmet", "riding"]


func define() -> void:
	test("FR-003 / AC-1, AC-3 on every screen: all texts follow the player's letters, also in the settings, the cabinet and the reminder", "t_letters")
	test("FR-004 / AC-1 on screen: arrows, WASD, the D-pad and the stick walk the character in all four directions with the camera behind", "t_walk")
	test("FR-013 / AC-2 on screen: arrows, WASD, the D-pad and the stick each change the speed by one step and turn the horse", "t_ride")
	test("FR-007 on screen: brushing, combing and hooves each work with the mouse, the keyboard and the gamepad", "t_care")
	test("FR-018 / AC-3 on screen: the explanations of care, gate, helmet and riding can each be skipped with the mouse, the keyboard and the gamepad, and the box names the key", "t_skip")
	test("FR-018 / AC-3 on screen: Space and gamepad A still brush and jump while something is explained, and skip nothing", "t_skip_space")
	test("FR-019 / AC-1 on every screen: with read-aloud on every message and question that appears is read by itself, and none is red", "t_messages")
	test("FR-019 / AC-2 on every screen: with read-aloud on every button and field says its name on focus", "t_names")
	test("FR-019 / AC-3 on every screen: every speaker button reads its text, with read-aloud on and off", "t_speakers")
	test("FR-015 / AC-1 and FR-019 on screen: the time read aloud is the time shown, by itself and with the speaker button", "t_time_aloud")
	test("NFR-003 on screen: when Toit, Maiused or Auhinnakapp opens the focus is in it, when it closes on its button, with keyboard and gamepad", "t_panel_focus")
	test("NFR-003 on every screen: every button is reached with the keyboard alone and with the gamepad alone, and the focus is a clear ring", "t_reach")
	test("NFR-003 on every screen: buttons of 48 × 48 pixels, letters of 24 pixels and contrast 4.5:1", "t_readable")
	test("NFR-003 on screen: a player goes from the stall to a finished ride and back with the keyboard alone and with the gamepad alone", "t_by_hand")


# ---------------------------------------------------------------- through all screens

## A page of requirements version 7 that is not there yet is reported by name.
func _offers(method: String) -> bool:
	return expect(core.has_method(method), "NOT IMPLEMENTED: core.gd has no method %s" % method)


## Brings a new player to every screen and calls look(name) there. The start screen and the new-player form belong to no
## player and come last.
func _everywhere(age: String, opts: Dictionary, look: Callable) -> void:
	var id := await guest("Anu", opts, age, false)
	await look.call("naming")
	for i in 2:
		var h: String = core.horses_needing_name()[0]
		core.name_horse(h, core.suggested_horse_name(h))
		await step(0.05)
	core.select_horse(horse_of_type(core, "pony")["id"])
	refill(core)
	await steps(0.2, 0.05)
	await look.call("stall")
	for panel in ["stall.feed", "stall.treats"]:
		await press_button(core.text(panel), "stall")
		await look.call(panel)
		await press_button(core.text("common.back"), panel)
	core.begin_care("brush")
	core.skip_explanation()
	await steps(0.1, 0.05)
	await look.call("brushing")
	core.travel_to("stall")
	if not (await _at_gate("the gate")).is_empty():
		core.skip_explanation()
		await steps(0.1, 0.05)
		await look.call("gate")
		solve(core)
		await steps(0.2, 0.05)
		await look.call("arena")
		core.mount()
		core.skip_explanation()
		await steps(0.2, 0.05)
		await look.call("mounted")
		core.start_course("pony")
		core.skip_explanation()
		await steps(0.2, 0.05)
		await look.call("riding")
		core.pause()
		await step(0.05)
		await look.call("pause in a ride")
		if _offers("open_controls") and core.open_controls():
			await step(0.05)
			await look.call("controls")
			core.close_controls()
			await step(0.05)
		core.pause_select("continue")
		await _finish(1)
		await steps(1.0, 0.05)
		await look.call("result")
		core.dismount()
	_to_stall()
	await steps(0.2, 0.05)
	await press_button(core.text("stall.cabinet"), "stall")
	await look.call("cabinet")
	await press_button(core.text("common.back"), "cabinet")
	if not core.course_unlocked("meadow") and await with_horse_at("meadow"):
		refill(core)
		core.mount()
		await steps(0.2, 0.05)
		await look.call("mounted at the closed Niidurada")
		core.dismount()
	core.open_parent_gate()
	await step(0.05)
	await look.call("parent gate")
	core.answer_parent_gate("")
	open_settings(core)
	core.set_setting("reminder_minutes", 15)
	await step(0.05)
	await look.call("settings")
	if _offers("open_graphics") and core.open_graphics():
		await step(0.05)
		await look.call("graphics")
		core.close_graphics()
		await step(0.05)
	core.request_delete_profile(id)
	await step(0.05)
	await look.call("deleting")
	core.cancel_delete()
	core.close_settings()
	for i in 1000:
		if core.screen() == "reminder":
			break
		core.advance(1.0)
	await step(0.05)
	if expect_eq(core.screen(), "reminder", "the screen after 15 minutes"):
		await look.call("reminder")
		core.reminder_select("continue")
		var g: Dictionary = core.open_parent_gate()
		core.answer_parent_gate(str(int(g["a"]) * int(g["b"])))
	core.pause()
	core.pause_select("switch_player")
	await step(0.05)
	await look.call("start")
	core.select_profile(id)
	await remove_guest(id)
	core.pause()
	core.pause_select("switch_player")
	if core.begin_new_profile():
		await steps(0.1, 0.05)
		await press_button(core.text("create.start"), "new player")
		await look.call("new player")
	close_game()      # the half-made player has no way back


# ---------------------------------------------------------------- letters

func t_letters():
	for letters in ["upper", "cursive"]:
		await _everywhere("7-9", {"letter_case": letters}, func(where):
			if where in ["start", "new player"]:
				return
			var font: String = core.font_path(letters)
			expect(ui.menu_panel().is_visible_in_tree(), "%s: no panel" % where)
			for c in ui.find_children("*", "Control", true, false):
				if not c.is_visible_in_tree() or c.is_queued_for_deletion() or c is LineEdit or text_of(c) == "" or text_of(c).contains(core.save_dir()):
					continue
				var used: Font = c.get_theme_font("normal_font" if c is RichTextLabel else "font")
				expect(letters != "upper" or text_of(c) == text_of(c).to_upper(), "%s: \"%s\" is not in capitals" % [where, text_of(c)])
				expect(used != null and used.resource_path == font, "%s: \"%s\" is not in the player's letters" % [where, text_of(c)]))
		if has_problems():
			break
	return done()


# ---------------------------------------------------------------- walking, riding and care with every device

## Holds or lets go one direction of a device, for the game's own input state.
func _hold(device: String, way: String, down: bool) -> void:
	for e in _events_of(device, way, down):
		Input.parse_input_event(e)
	Input.flush_buffered_events()


## The events one press (or release) really makes: a stick passes through several places on its way.
func _events_of(device: String, way: String, down: bool) -> Array:
	var out := []
	match device:
		"arrows", "WASD":
			var e := InputEventKey.new()
			e.keycode = (ARROWS if device == "arrows" else WASD)[way]
			e.physical_keycode = e.keycode
			e.pressed = down
			out.append(e)
		"D-pad":
			var e := InputEventJoypadButton.new()
			e.button_index = DPAD[way]
			e.pressed = down
			out.append(e)
		"stick":
			for x in ([0.2, 0.45, 0.7, 0.9, 1.0] if down else [0.8, 0.4, 0.1, 0.0]):
				var e := InputEventJoypadMotion.new()
				e.axis = STICK[way][0]
				e.axis_value = STICK[way][1] * x
				out.append(e)
	return out


func t_walk():
	if not await fresh("7-9"):
		return done()
	core.travel_to("paddock")
	_until_location("paddock")
	var home: Vector3 = world.player().global_position
	for device in ["arrows", "WASD", "D-pad", "stick"]:
		for way in ["left", "right", "up", "down"]:
			world.debug_place_player(flat(home))
			await steps(1.5, 0.05)
			var from := flat(world.player().global_position)
			var ahead := flat(-world.camera().global_basis.z).normalized()      # what "up" is on the screen now (FR-004 AC-5)
			_hold(device, way, true)
			await steps(0.7, 0.05)
			var gone := flat(world.player().global_position) - from
			_hold(device, way, false)
			await step(0.05)
			var rest := flat(world.player().global_position)
			await steps(0.3, 0.05)
			var want := ahead.rotated(deg_to_rad({"left": -90.0, "right": 90.0, "up": 0.0, "down": 180.0}[way]))
			expect(gone.length() > 0.5 and gone.normalized().dot(want) > 0.9, "%s, %s: the character moved by %s, on the screen that way was %s" % [device, way, gone, want])
			expect(flat(world.player().global_position).distance_to(rest) < 0.1, "%s, %s: the character walks on after the key is let go" % [device, way])
			var cam: Camera3D = world.camera()
			var away: float = cam.global_position.distance_to(world.player().global_position)
			expect(away > 1.0 and away < 9.0 and not cam.is_position_behind(world.player().global_position), "%s, %s: the camera is %.1f m away" % [device, way, away])
	return done()


func t_ride():
	for device in ["arrows", "WASD", "D-pad", "stick"]:
		if not await fresh("7-9") or not await start_ride("pony"):
			return done()
		var press := func(way: String, down: bool):
			for e in _events_of(device, way, down):
				send(e)
		var order := ["walk", "trot", "canter", "trot", "walk", "halt"]
		for i in order.size():
			var way := "up" if i < 3 else "down"
			press.call(way, true)
			press.call(way, false)
			await step(0.02)
			expect_eq(core.ride_state()["gait"], order[i], "%s: the gait after pressing %s once more" % [device, way])
		set_gait("walk")
		for way in ["right", "left"]:
			var from: float = core.ride_state()["heading"]
			press.call(way, true)
			await steps(0.2, 0.05)
			press.call(way, false)
			var turned := wrapf(float(core.ride_state()["heading"]) - from, -180.0, 180.0)
			expect(turned > 1.0 if way == "right" else turned < -1.0, "%s: %s turns the horse by %.1f°" % [device, way, turned])
			var then: float = core.ride_state()["heading"]
			await steps(0.2, 0.05)
			expect(absf(wrapf(float(core.ride_state()["heading"]) - then, -180.0, 180.0)) < 0.5, "%s: the horse goes on turning after %s is let go" % [device, way])
		var cam: Vector3 = world.camera().global_position - world.horse_node(core.selected_horse()).global_position
		expect(horse_body() != null and cam.dot(horse_body().forward()) < -1.0, "%s: the horse is not seen from behind" % device)
	return done()


func t_care():
	var id := await guest("Anu", {}, "7-9")
	for action in ["brush", "comb", "hooves"]:
		for device in ["mouse", "keyboard", "gamepad"]:
			set_all_bars(core, 40.0)
			await steps(0.3, 0.05)
			if not await press_button(core.text("care." + action), "stall"):
				return done()
			core.skip_explanation()
			var over := Vector2(world.camera().unproject_position(horse_body().bone("Torso")))
			for i in 200:
				if core.care_action() == "":
					break
				match device:
					"mouse":
						mouse_to(over + Vector2(40 if i % 2 == 0 else -40, 0), Vector2(80 if i % 2 == 0 else -80, 0))
					"keyboard":
						key(KEY_SPACE, true)
						key(KEY_SPACE, false)
					_:
						pad(JOY_BUTTON_A, true)
						pad(JOY_BUTTON_A, false)
				await step(0.02)
			expect(float(core.bars()["clean"]) > 45.0, "%s with the %s does not make the horse cleaner" % [core.text("care." + action), device])
			core.travel_to("stall")
	await remove_guest(id)
	return done()


# ---------------------------------------------------------------- skipping the explanations

func _skip_event(device: String) -> InputEvent:
	if not InputMap.has_action("skip"):
		return null
	for e in InputMap.action_get_events("skip"):
		if device == "keyboard" and e is InputEventKey or device == "gamepad" and e is InputEventJoypadButton:
			return e
	return null


func _press_skip(device: String) -> void:
	if device == "mouse":
		if expect(named("common.next").size() == 1, "there is no button \"%s\"" % core.text("common.next")):
			await click(named("common.next")[0])
		return
	var e := _skip_event(device)
	if e == null:
		return
	if e is InputEventKey:
		var code: Key = e.keycode if e.keycode != KEY_NONE else e.physical_keycode
		await press_key(code, String.chr(code).to_lower().unicode_at(0) if code < 128 else 0)
	else:
		pad(e.button_index, true)
		pad(e.button_index, false)
		await step(0.02)
	await step(0.02)


## Brings the player to the first time of a topic, with the explanation on the screen.
func _first_time(topic: String) -> bool:
	match topic:
		"care":
			core.begin_care("brush")
		"gate":
			if not await with_horse_at("paddock"):
				return false
			core.lead_horse_to("arena")
		"helmet":
			solve(core)
			_until_location("arena")
			refill(core)
			core.mount()
		"riding":
			core.start_course("pony")
	await steps(0.2, 0.05)
	return expect(core.speaking().has("explain." + topic), "the first time of %s is not explained by voice" % topic)


func t_skip():
	# The action may not mean anything else in the game or its menus.
	for device in ["keyboard", "gamepad"]:
		var e := _skip_event(device)
		if not expect(e != null, "NOT IMPLEMENTED: the input action \"skip\" has no %s event" % device):
			continue
		for action in InputMap.get_actions():
			if action != &"skip" and not (action.begins_with("ui_text") or action.begins_with("ui_graph") or action.begins_with("ui_file") or action.begins_with("ui_colorpicker")):
				expect(not InputMap.event_is_action(e, action, true), "\"skip\" on the %s is also \"%s\"" % [device, action])
	for device in ["mouse", "keyboard", "gamepad"]:
		if device != "mouse" and _skip_event(device) == null:
			continue
		var id := await guest("Anu", {}, "7-9")
		for topic in TOPICS:
			if not await _first_time(topic):
				return done()
			var who := "explanation of %s, %s" % [topic, device]
			var box := named("common.next")
			if not expect(box.size() == 1, "%s: no button \"%s\" to skip it" % [who, core.text("common.next")]):
				return done()
			expect(_picture_with(box[0]), "%s: there is no picture of at least 64 pixels with it" % who)
			if topic == "gate" and not controls("LineEdit").is_empty():
				controls("LineEdit")[0].grab_focus()      # the player has begun to answer
				await hush_names()
			if device != "mouse":
				_names_key(who, device)
			var before := [core.screen(), core.location(), core.care_action(), core.ride_state()["on_course"], core.ride_state()["gait"]]
			var typed: String = controls("LineEdit")[0].text if topic == "gate" else ""
			await _press_skip(device)
			expect(not core.speaking().has("explain." + topic), "%s: the voice goes on" % who)
			expect(named("common.next").is_empty(), "%s: it stays on the screen" % who)
			expect_eq([core.screen(), core.location(), core.care_action(), core.ride_state()["on_course"], core.ride_state()["gait"]], before, "%s: skipping did something else too" % who)
			if topic == "gate":
				expect_eq(controls("LineEdit")[0].text, typed, "%s: skipping wrote something in the answer" % who)
			core.skip_explanation()
			if topic == "care":
				core.travel_to("stall")
		await remove_guest(id)
	return done()


## Lets the name of a control that has just got the focus end, but not an explanation.
func hush_names() -> void:
	for i in 100:
		if core.speaking().is_empty() or core.speaking()[0].begins_with("explain."):
			return
		await step(0.05)


## Beside the explanation stands which key and which gamepad button skip it.
func _names_key(who: String, device: String) -> void:
	var e := _skip_event(device)
	var name := ""
	if e is InputEventKey:
		name = OS.get_keycode_string(e.keycode if e.keycode != KEY_NONE else e.physical_keycode)
	else:
		name = PAD_NAMES.get(e.button_index, "")
	var beside := texts_shown().filter(func(t): return not ui.menu_panel().is_ancestor_of(t["control"])).map(func(t): return t["text"])
	var re := RegEx.create_from_string("(?<![\\p{L}\\d])%s(?![\\p{L}\\d])" % name.to_upper())
	expect(name != "" and beside.any(func(s): return re.search(s.to_upper()) != null), "%s: the box does not say that \"%s\" skips it, only %s" % [who, name, beside])


func t_skip_space():
	var id := await guest("Anu", {}, "5-6")
	if not await _first_time("care"):
		return done()
	for device in ["keyboard", "gamepad"]:
		var before: float = _percent_shown()
		if device == "keyboard":
			await press_key(KEY_SPACE)
		else:
			pad(JOY_BUTTON_A, true)
			pad(JOY_BUTTON_A, false)
			await step(0.02)
		expect(_percent_shown() > before, "%s: brushing stops while care is explained" % device)
		expect(core.speaking().has("explain.care"), "%s: brushing skips the explanation" % device)
	core.travel_to("stall")
	if not await _first_time("gate") or not await _first_time("helmet") or not await _first_time("riding"):
		return done()
	for i in 400:
		if float(core.ride_state()["takeoff_in"]) <= 0.0:
			break
		tick(0.02)
	core.speak("explain.riding")      # as long as the first one would last in the slowest case
	await step(0.02)
	await press_key(KEY_SPACE)
	for i in 100:
		if core.ride_state()["obstacles_cleared"] > 0:
			break
		await step(0.02)
	expect(core.ride_state()["obstacles_cleared"] == 1 and core.ride_state()["faults"] == 0, "Space does not jump while riding is explained")
	await remove_guest(id)
	return done()


func _percent_shown() -> float:
	for s in words():
		var m := RegEx.create_from_string("(\\d+) ?%").search(s)
		if m != null:
			return float(m.get_string(1))
	return -1.0


# ---------------------------------------------------------------- read aloud

## Texts over the 3D view: messages that come and go (not the box of an explanation).
func _messages() -> Array:
	return texts_shown().filter(func(t):
		if ui.menu_panel().is_ancestor_of(t["control"]) or t["control"] is BaseButton:
			return false
		var p: Node = t["control"].get_parent()
		return not (p is Container)).map(func(t): return t["text"])


## Everything the messages say in the next seconds must be heard too.
func _messages_heard(what: String, seconds := 9.0) -> void:
	var seen := []
	var said := []
	for i in ceili(seconds / 0.05):
		for m in _messages():
			if not seen.has(m):
				seen.append(m)
		for k in core.speaking():
			if not said.has(norm(core.text(k))):
				said.append(norm(core.text(k)))
		await step(0.05)
	if core.horses_needing_name().is_empty():
		var name: String = core.horses().filter(func(h): return h["id"] == core.selected_horse())[0]["name"]
		said = said.map(func(s): return s.replace("{horse}", name))
	not_red(what)
	expect(not seen.is_empty(), "%s: there is no message" % what)
	for m in seen:
		expect(said.has(m), "%s: \"%s\" is on the screen but is not read; heard is %s" % [what, m, said])


## A question or message inside the panel.
func _prompt_heard(what: String, key: String, seconds := 6.0) -> void:
	expect(reads(core.text(key)), "%s: \"%s\" is not on the screen" % [what, core.text(key)])
	not_red(what)
	var said := await heard(seconds, func(k): return k.has(key))
	expect(said.has(key), "%s: \"%s\" is on the screen but is not read; heard is %s" % [what, core.text(key), said])


func t_messages():
	var id := await guest("Anu", {"read_aloud": true}, "5-6", false)
	for i in 2:
		await _prompt_heard("naming horse %d" % (i + 1), "horse.name_title")
		var f := field("naming")
		if f == null:
			return done()
		await write_in(f, "Tuisk2")
		await press_button(core.text("common.done"), "naming")
		await _prompt_heard("a name with a number", "name.invalid_chars")
		await write_in(field("naming"), ["Täpi", "Tuisk"][i])
		await press_button(core.text("common.done"), "naming")
		await step(0.05)
	for h in core.horses():
		refill(core, h["id"])
	await steps(6.0, 0.1)      # older messages are gone
	for bar in ["food", "water", "energy", "clean"]:
		await hush()
		core.debug_set_bar(core.selected_horse(), bar, 15.0)
		await _signal(bar)
		refill(core)
		await steps(5.0, 0.1)
	await press_button(core.text("stall.cabinet"), "stall")
	await _messages_heard("the empty cabinet")
	for i in 4:
		core.feed("carrot")
	await _messages_heard("the fourth treat")
	if not await with_horse_at("arena"):
		return done()
	await hush()
	await steps(5.0, 0.1)
	core.mount()
	await _messages_heard("mounting with tummy ache")
	core.dismount()
	_pass_time(200.0)
	var task := await _at_gate("the gate")
	if task.is_empty():
		return done()
	for k in task["speech"]:
		expect((await heard(12.0, func(all): return all.has(k))).has(k), "the task: %s is not read" % core.text(k))
	for i in 3:
		await click(_answer_button(task, wrong_index(task)))
		await _messages_heard("wrong answer %d" % (i + 1), 12.0)
	solve(core)
	await _messages_heard("the right answer")
	refill(core)
	core.mount()
	core.start_course("pony")
	core.skip_explanation()
	for i in 800:
		if core.ride_state()["faults"] > 0:
			break
		await step(0.05)
	await _messages_heard("no jump in front of the obstacle", 3.0)
	await _finish(0)
	await _messages_heard("the end of the ride", 20.0)
	core.dismount()
	if not core.course_unlocked("meadow") and await with_horse_at("meadow"):
		refill(core)
		await hush()
		core.mount()
		await step(0.05)
		await _prompt_heard("the closed Niidurada", "course.locked", 20.0)
		core.dismount()
	await steps(6.0, 0.1)      # older messages are gone
	open_settings(core)
	core.set_setting("reminder_minutes", 15)
	core.close_settings()
	for i in 1000:
		if core.screen() == "reminder":
			break
		core.advance(1.0)
	await _messages_heard("the reminder")
	core.reminder_select("continue")
	var g: Dictionary = core.open_parent_gate()
	core.answer_parent_gate(str(int(g["a"]) * int(g["b"])))
	await remove_guest(id)
	# Ages 7+ may type something that is not a number.
	id = await guest("Anu", {"read_aloud": true}, "7-9")
	if not (await _at_gate("the gate")).is_empty():
		core.skip_explanation()
		await hush()
		await write_in(field("the gate"), "abc")
		await press_key(KEY_ENTER)
		await _messages_heard("letters instead of a number")
		solve(core)
	await remove_guest(id)
	return done()


## The sign of a low bar may be a message or only the blinking picture; a message must be read.
func _signal(bar: String) -> void:
	var seen := []
	var said := []
	for i in 100:
		for m in _messages():
			if not seen.has(m):
				seen.append(m)
		for k in core.speaking():
			said.append(norm(core.text(k)))
		await step(0.05)
	for m in seen:
		expect(said.has(m), "low %s: \"%s\" is on the screen but is not read" % [bar, m])


func t_names():
	var silent := {}
	await _everywhere("5-6", {"read_aloud": true}, func(where):
		if where in ["start", "new player", "parent gate"]:
			return      # no player whose read-aloud is on, or the parent's task (FR-025 AC-1)
		await hush()
		for c in ui.menu_panel().find_children("*", "Control", true, false):
			if not is_instance_valid(c) or not (c is BaseButton or c is LineEdit or c is Slider) or not c.is_visible_in_tree() or c.focus_mode == Control.FOCUS_NONE:
				continue
			tree().root.gui_release_focus()
			c.grab_focus()
			# "15 minutit" is read as its number; a field or slider has no name on itself.
			var key: String = core.speaking()[0] if not core.speaking().is_empty() else ""
			var name := name_of(c) if c is BaseButton else ""
			if where == "graphics":
				name = name.get_slice(" · ", 0)      # the size in pixels is not read (FR-039 AC-9)
			if key == "" or name != "" and norm(core.text(key)) != name and not (key.begins_with("num.") and name.begins_with(key.substr(4) + " ")):
				silent["%s: %s" % [where, name if name != "" else c.get_class()]] = key
		tree().root.gui_release_focus()
		await hush())
	expect(silent.is_empty(), "focused with read-aloud on, these are heard as: %s" % [silent])
	return done()


func t_speakers():
	for on in [true, false]:
		var seen := []
		await _everywhere("5-6", {"read_aloud": on}, func(where):
			for i in named("common.speaker").size():
				await hush()
				var b: Array = named("common.speaker")
				if i >= b.size():
					return
				await click(b[i])
				tree().root.gui_release_focus()
				var said := await heard(3.0)
				expect(said.any(func(k): return k != "common.speaker"), "%s, read-aloud %s: the speaker button is silent" % [where, on])
				seen.append(where)
			await hush())
		for where in ["naming", "gate", "result", "cabinet", "new player"]:
			expect(seen.has(where), "%s has no speaker button" % where)
	return done()


# ---------------------------------------------------------------- the time

func t_time_aloud():
	var id := await guest("Anu", {"read_aloud": true}, "7-9")
	var tenths := {}
	for wait in [0.0, 0.32, 0.56, 0.72, 0.88]:
		if not await start_ride("pony"):
			return done()
		core.skip_explanation()
		await steps(wait, 0.04)
		if not await _finish(1):
			return done()
		var r: Dictionary = core.last_ride_result()
		var parts: PackedStringArray = r["time_text"].split(",")
		if int(parts[0]) == int(parts[1]):
			continue      # the same number twice in a row cannot be told from one
		tenths[parts[1]] = true
		expect(reads(r["time_text"]), "the time %s is not shown, only %s" % [r["time_text"], words()])
		for way in ["by itself", "speaker button"]:
			if way == "speaker button":
				await hush()
				if not await press_button(core.text("common.speaker"), "result"):
					return done()
				tree().root.gui_release_focus()
			_time_said(await listen(40.0, 2.0), parts, "%s, %s" % [r["time_text"], way])
	expect(tenths.keys().any(func(t): return int(t) >= 5), "no ride ended with more than half a second over: %s" % [tenths.keys()])
	await remove_guest(id)
	return done()


## Between "Aeg" and "Vead" the seconds are heard and, unless they are 0, the tenths.
func _time_said(said: Array, parts: PackedStringArray, who: String) -> void:
	var from := said.find("ride.time")
	var to := said.find("ride.faults")
	if not expect(from >= 0 and to > from, "%s: the time is not read before the faults, heard is %s" % [who, said]):
		return
	var numbers := said.slice(from, to).filter(func(k): return k.begins_with("num.")).map(func(k): return int(k.substr(4)))
	var want := [int(parts[0]), int(parts[1])]
	expect(numbers == want or want[1] == 0 and numbers == [want[0]], "%s: the numbers read as the time are %s, expected %s" % [who, numbers, want])


# ---------------------------------------------------------------- menus without a mouse

func _focus() -> Control:
	return tree().root.gui_get_focus_owner()


func _focusable() -> Array:
	return ui.menu_panel().find_children("*", "Control", true, false).filter(func(c):
		return c.is_visible_in_tree() and not c.is_queued_for_deletion() and c.focus_mode != Control.FOCUS_NONE and (c is BaseButton or c is LineEdit or c is Slider) and not (c is BaseButton and c.disabled))


## Ways from a control: {what to press: control}. The arrows move the cursor of a field, left and right also a slider; Tab goes
## on from everything, but a gamepad has no Tab, and on the farm Tab goes back to walking (FR-038 AC-2).
func _ways(c: Control, device: String) -> Dictionary:
	var out := {}
	var farm: bool = core.screen() == "farm" and core.horses_needing_name().is_empty()
	if device == "keyboard" and not farm and c.find_next_valid_focus() != null:
		out["tab"] = c.find_next_valid_focus()
	for way in SIDES:
		if c is LineEdit and device == "keyboard" or (c is LineEdit or c is Slider) and way in ["left", "right"]:
			continue
		var next := c.find_valid_focus_neighbor(SIDES[way])
		if next != null and next != c:
			out[way] = next
	return out


## What to press to get from one control to another, or null.
func _way(device: String, from: Control, to: Control):
	var known := {from: []}
	var queue := [from]
	while not queue.is_empty():
		var c: Control = queue.pop_front()
		if c == to:
			return known[c]
		var ways := _ways(c, device)
		for w in ways:
			if not known.has(ways[w]):
				known[ways[w]] = known[c] + [w]
				queue.append(ways[w])
	return null


func _press(device: String, what: String) -> void:
	if device == "keyboard":
		await press_key({"ok": KEY_ENTER, "menu": KEY_TAB, "tab": KEY_TAB, "pause": KEY_ESCAPE, "jump": KEY_SPACE}.get(what, ARROWS.get(what)))
	else:
		var b: JoyButton = {"ok": JOY_BUTTON_A, "menu": JOY_BUTTON_Y, "pause": JOY_BUTTON_START, "jump": JOY_BUTTON_A}.get(what, DPAD.get(what))
		pad(b, true)
		pad(b, false)
		await step(0.02)
	await step(0.02)


## Goes to a button with real presses and presses it.
func _choose(device: String, name: String, where: String) -> bool:
	if _focus() == null:
		await _press(device, "menu")
	if not expect(_focus() != null, "%s, %s: nothing has the focus" % [where, device]):
		return false
	var all := _focusable().filter(func(c): return c is BaseButton and name_of(c) == norm(name))
	if not expect(not all.is_empty(), "%s: no button \"%s\" that can have the focus, there are %s" % [where, name, _focusable().map(func(c): return name_of(c) if c is BaseButton else c.get_class())]):
		return false
	var way = _way(device, _focus(), all[0])
	if not expect(way != null, "%s, %s: \"%s\" cannot be reached" % [where, device, name]):
		return false
	var trail := []
	for w in way:
		await _press(device, w)
		trail.append(name_of(_focus()) if _focus() is BaseButton else str(_focus()))
	if not expect(_focus() == all[0], "%s, %s: after %s the focus is not on \"%s\", it went over %s" % [where, device, way, name, trail]):
		return false
	await _press(device, "ok")
	return true


func t_panel_focus():
	for device in ["keyboard", "gamepad"]:
		var id := await guest("Anu", {}, "5-6")
		if not await start_ride("pony") or not await _finish(0):      # something for the cabinet
			return done()
		core.dismount()
		_to_stall()
		await steps(0.3, 0.05)
		for panel in {"stall.feed": ["food.hay"], "stall.treats": ["food.carrot"], "stall.cabinet": ["common.speaker", "common.back"]}:
			var who := "%s, %s" % [core.text(panel), device]
			if not await _choose(device, core.text(panel), "stall"):
				return done()
			var first: Array = {"stall.feed": ["food.hay"], "stall.treats": ["food.carrot"], "stall.cabinet": ["common.speaker", "common.back"]}[panel]
			var got := _focus()
			expect(got != null and first.any(func(k): return name_of(got) == norm(core.text(k))), "%s: after opening, the focus is on \"%s\", not on the first thing in it" % [who, name_of(got) if got is BaseButton else "nothing"])
			if not await _choose(device, core.text("common.back"), core.text(panel)):
				return done()
			got = _focus()
			expect(got is BaseButton and name_of(got) == norm(core.text(panel)), "%s: after closing, the focus is on \"%s\", not on the button that opened it" % [who, name_of(got) if got is BaseButton else "nothing"])
			tree().root.gui_release_focus()
		await remove_guest(id)
	return done()


func t_reach():
	var bad := {}
	var look := func(where):
		if where in ["riding", "brushing"]:
			return      # Space and gamepad A jump and brush there; pausing has a key of its own
		if _focus() == null:
			await _press("keyboard", "menu")
		var all := _focusable()
		if _focus() == null or not all.has(_focus()):
			bad[where] = "nothing has the focus"
			return
		for device in ["keyboard", "gamepad"]:
			var lost: Array = all.filter(func(c): return _way(device, _focus(), c) == null).map(func(c): return name_of(c) if c is BaseButton else c.get_class())
			if not lost.is_empty():
				bad["%s, %s" % [where, device]] = "not reached: %s" % [lost]
		var mouse_only: Array = ui.menu_panel().find_children("*", "BaseButton", true, false).filter(func(b): return b.is_visible_in_tree() and not b.is_queued_for_deletion() and b.focus_mode == Control.FOCUS_NONE and name_of(b) != norm(core.text("pause.title"))).map(name_of)
		if not mouse_only.is_empty():
			bad[where + ", mouse only"] = mouse_only
		var ring: StyleBox = _focus().get_theme_stylebox("focus")
		var panel: Color = ui.menu_panel().get_theme_stylebox("panel").bg_color
		if not (ring is StyleBoxFlat and ring.border_width_left >= 3 and Body.contrast(ring.border_color, Color(panel, 1.0)) >= 3.0):
			bad[where + ", ring"] = "the focus is not a ring of 3 pixels with contrast 3:1"
	for age in ["5-6", "7-9"]:      # the small ones have more places to go
		await _everywhere(age, {}, look)
	expect(bad.is_empty(), "without a mouse: %s" % [bad])
	return done()


func t_readable():
	var bad := {}
	for age in ["5-6", "7-9"]:
		await _everywhere(age, {}, func(where):
			for c in ui.find_children("*", "Control", true, false):
				if not c.is_visible_in_tree() or c.is_queued_for_deletion() or opacity(c) < 0.3:
					continue
				var name := text_of(c).left(30)
				if c is BaseButton and (c.size.x < 47.5 or c.size.y < 47.5):
					bad["%s: button %s" % [where, name_of(c)]] = "%s pixels" % c.size
				if name == "":
					continue
				var size: int = c.get_theme_font_size("normal_font_size" if c is RichTextLabel else "font_size")
				if size < 24:
					bad["%s: %s" % [where, name]] = "letters of %d pixels" % size
				var best := _contrast(c)
				if best < 4.5:
					bad["%s: %s " % [where, name]] = "contrast %.1f" % best)
	expect(bad.is_empty(), "too small or too pale: %s" % [bad])
	return done()


## Contrast of a text with what is behind it; a see-through panel counts with the worst of black and white below. A chosen
## button (button_pressed) has its own background and its own text colour, and both are taken (decision F551A051).
func _contrast(c: Control) -> float:
	var drawn := "font_pressed_color" if c is BaseButton and c.button_pressed else "font_color"
	var ink: Color = c.get_theme_color("default_color" if c is RichTextLabel else drawn)
	if c.has_theme_constant("outline_size") and c.get_theme_constant("outline_size") >= 4:
		return Body.contrast(ink, c.get_theme_color("font_outline_color"))
	var n: Node = c
	while n is Control:
		var box: StyleBox = null
		if n is BaseButton:
			box = n.get_theme_stylebox("pressed" if n.button_pressed else "normal")
		elif n is LineEdit:
			box = n.get_theme_stylebox("normal")
		elif n is PanelContainer or n is Panel:
			box = n.get_theme_stylebox("panel")
		if box is StyleBoxFlat and box.bg_color.a > 0.85:
			return minf(Body.contrast(ink, Color.BLACK.blend(box.bg_color)), Body.contrast(ink, Color.WHITE.blend(box.bg_color)))
		n = n.get_parent()
	return 1.0


func t_by_hand():
	for device in ["keyboard", "gamepad"]:
		var id := await guest("Anu", {}, "5-6", false)
		for i in 2:
			if not await _choose(device, core.text("common.done"), "naming"):
				return done()
			await step(0.05)
		if not expect(core.horses_needing_name().is_empty(), "%s: the offered names are not taken" % device):
			return done()
		core.debug_set_bar(core.selected_horse(), "food", 30.0)
		await steps(0.2, 0.05)
		for wanted in [[core.text("stall.feed"), "stall"], [core.text("food.hay"), "food"], [core.text("common.back"), "food"], [core.text("care.water"), "stall"], [core.text("act.lead.paddock"), "stall"]]:
			if not await _choose(device, wanted[0], wanted[1]):
				return done()
		expect(float(core.bars()["food"]) >= 59.0, "%s: feeding does not work" % device)
		for i in 100:
			if core.location() == "paddock":
				break
			await step(0.1)
		if not await _choose(device, core.text("act.lead.arena"), "paddock") or not expect_eq(core.screen(), "gate", "%s: the screen after leading the horse out" % device):
			return done()
		core.skip_explanation()
		await step(0.05)
		var right := _answer_button(core.current_task(), correct_index(core.current_task()))
		if right == null or not await _choose(device, name_of(right), "gate"):
			return done()
		if not expect_eq(core.location(), "arena", "%s: the place after the right answer" % device):
			return done()
		refill(core)
		for wanted in [[core.text("act.mount"), "arena"], [core.text("act.start.pony"), "mounted"]]:
			if not await _choose(device, wanted[0], wanted[1]):
				return done()
			await steps(0.2, 0.05)
		var jumped := -1
		for i in 6000:
			var st: Dictionary = core.ride_state()
			if not st["on_course"]:
				break
			if jumped != st["obstacles_cleared"] and float(st["takeoff_in"]) <= 0.0:
				jumped = st["obstacles_cleared"]
				await _press(device, "jump")
			else:
				tick(0.02)
		expect(core.last_ride_result().get("faults") == 0, "%s: the ride did not end without a fault: %s" % [device, core.last_ride_result()])
		await steps(2.0, 0.05)
		if not await _choose(device, core.text("act.dismount"), "result"):
			return done()
		await _press(device, "pause")
		if not await _choose(device, core.text("pause.switch_player"), "pause") or not await _choose(device, "Anu", "start"):
			return done()
		expect_eq(core.profile().get("name", ""), "Anu", "%s: the player chosen on the start screen" % device)
		await remove_guest(id)
	return done()
