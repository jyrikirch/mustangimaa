extends "res://tests/acceptance/game/suites/test_ui_everywhere.gd"
## FR-037: a click of human length works everywhere. All other screen tests click for 0.13 s (ui_suite.gd, HOLD); here are the other
## lengths, a hand that moves a little, sliders, text fields, and walking on after a click. The check in the finished exe is
## static/mouse.test.mjs with tools/release/click-exe.ps1.

const LENGTHS := [0.05, 0.13, 0.5, 1.0]
const YARD := Vector2(-18, 12)      # open ground on all sides
const OUTSIDE := 30.0               # pixels beside a button

var _bad := {}
var _clicked := {}                  # screen -> number of buttons


func define() -> void:
	test("FR-037 / AC-1 and AC-2 on every screen: every button acts exactly once when it is held for 0.05, 0.13, 0.5 or 1 s, also when the hand moves 10 pixels, and not at all when let go outside", "t_every_button")
	test("FR-037 / AC-1 on screen: in real time the farm menu, the gear, the pause and the settings do what they say exactly once, however long the click lasts", "t_effects")
	test("FR-037 / AC-3 on screen: a click and a drag of 0.05 to 1 s take a slider to the pointer", "t_sliders")
	test("FR-037 / AC-3 on screen: after a click of 0.05 to 1 s in a text field the letters typed appear in it", "t_fields")
	test("FR-037 / AC-4 on screen: 0.2 s after a click on the farm panel or on an empty place the arrows and WASD walk again", "t_walk_on")


# ---------------------------------------------------------------- every button

## How often a button acts during something. What the game does then is taken off for the moment, so that also "Välju" can be
## pressed and the screen stays.
func _acts(b: BaseButton, during: Callable) -> int:
	var off := []
	for s: Signal in [b.pressed, b.toggled]:
		for c in s.get_connections():
			off.append([s, c["callable"], c["flags"]])
			s.disconnect(c["callable"])
	var n := [0]
	var count := func(): n[0] += 1
	b.pressed.connect(count)
	var on := b.button_pressed
	await during.call()
	if is_instance_valid(b):
		b.pressed.disconnect(count)
		b.set_pressed_no_signal(on)
		for o in off:
			o[0].connect(o[1], o[2])
	return n[0]


## Presses in the middle and lets go at another place.
func _slip(b: Control, by: Vector2, seconds := HOLD) -> void:
	await scroll_to(b)
	var at := b.get_global_rect().get_center()
	await hold_mouse(at, at + by, seconds)
	await step(0.02)


func _outside(b: Control) -> Vector2:
	var r := b.get_global_rect()
	var right := r.end.x + OUTSIDE < SCREEN.x
	return Vector2((r.size.x / 2.0 + OUTSIDE) * (1.0 if right else -1.0), 0.0)


func _click_all(where: String) -> void:
	var all := ui.find_children("*", "BaseButton", true, false).filter(func(b): return b.is_visible_in_tree() and not b.is_queued_for_deletion() and not b.disabled)
	_clicked[where] = all.size()
	for b in all:
		if not is_instance_valid(b) or not b.is_visible_in_tree():
			continue      # an explanation that has ended meanwhile
		var who := "%s, \"%s\"" % [where, name_of(b)]
		if b.pressed.get_connections().is_empty():
			_bad[who] = "nothing is connected to its signal \"pressed\""
			continue
		var wrong := []
		for s in LENGTHS:
			var n := await _acts(b, func(): await click(b, s))
			if not is_instance_valid(b):
				break
			if n != 1:
				wrong.append("held %.2f s: acts %d times" % [s, n])
		if is_instance_valid(b):
			var moved := await _acts(b, func(): await _slip(b, Vector2(8, 6)))
			if moved != 1:
				wrong.append("the hand moves 10 pixels: acts %d times" % moved)
		if is_instance_valid(b):
			var left := await _acts(b, func(): await _slip(b, _outside(b)))
			if left != 0:
				wrong.append("let go outside: acts %d times" % left)
		if not wrong.is_empty():
			_bad[who] = ", ".join(PackedStringArray(wrong))


func t_every_button():
	_bad = {}
	_clicked = {}
	await _everywhere("5-6", {}, _click_all)
	# What the way through the screens leaves out: the box of an explanation and the answers of the older ones.
	var id := await guest("Anu", {}, "7-9")
	core.begin_care("brush")
	await steps(0.2, 0.05)
	await _click_all("explanation")
	core.skip_explanation()
	core.travel_to("stall")
	if not (await _at_gate("the gate")).is_empty():
		core.skip_explanation()
		await steps(0.1, 0.05)
		await _click_all("gate, ages 7-9")
		solve(core)
	await remove_guest(id)
	for where in ["naming", "stall", "stall.feed", "stall.treats", "gate", "arena", "mounted", "riding", "pause in a ride", "controls", "result", "cabinet",
			"parent gate", "settings", "graphics", "deleting", "reminder", "start", "new player", "explanation"]:
		expect(_clicked.get(where, 0) > 0, "%s: there was no button to click" % where)
	expect(_bad.is_empty(), "%d buttons do not take a click of a person: %s" % [_bad.size(), _bad])
	return done()


# ---------------------------------------------------------------- what the click does

## The same click in real time, so that everything that goes by the clock (the name under a resting mouse) takes part.
func _real_click(b: Control, seconds: float) -> void:
	await scroll_to(b)
	var at := b.get_global_rect().get_center()
	mouse_to(at)
	mouse_button(at, true)
	var from := Time.get_ticks_msec()
	var last := from
	while last - from < seconds * 1000.0:
		OS.delay_msec(12)
		var now := Time.get_ticks_msec()
		await step((now - last) / 1000.0)
		last = now
	mouse_button(at, false)
	await step(0.02)
	await step(0.02)


func _real_press(key_: String, where: String, seconds: float) -> bool:
	var all := named(key_)
	if not expect(all.size() == 1, "%s: %d buttons \"%s\"" % [where, all.size(), core.text(key_)]):
		return false
	await _real_click(all[0], seconds)
	return true


func t_effects():
	var id := await guest("Anu", {"read_aloud": true}, "5-6")
	# 0: a tap whose press and release come in one frame worked before and still must.
	for s in [0.0] + LENGTHS:
		var who := "a click of %.2f s" % s
		var horse: String = core.selected_horse()
		if not await _real_press("stall.switch_horse", "stall", s):
			break
		expect(core.selected_horse() != horse, "%s on \"%s\" does not change the horse, or changes it twice" % [who, core.text("stall.switch_horse")])
		if not await _real_press("pause.title", "stall", s):
			break
		if expect_eq(core.screen(), "pause", "%s on the pause button: the screen" % who):
			await _real_press("pause.continue", "pause", s)
			expect_eq(core.screen(), "farm", "%s on Jätka: the screen" % who)
		core.pause_select("continue")
		await step(0.05)
		if not await _real_press("parent.title", "stall", s):
			break
		expect_eq(core.screen(), "parent_gate", "%s on the gear: the screen" % who)
		core.answer_parent_gate("")
		open_settings(core)
		await step(0.05)
		for level in ["low", "high"]:
			await _real_press("gq." + level, "settings", s)
			expect_eq(core.settings()["graphics_quality"], level, "%s on %s: the quality" % [who, core.text("gq." + level)])
		core.set_setting("graphics_quality", "medium")
		await _real_press("common.close", "settings", s)
		expect_eq(core.screen(), "farm", "%s on Sulge: the screen" % who)
		core.close_settings()
		await step(0.05)
	await remove_guest(id)
	return done()


# ---------------------------------------------------------------- sliders and fields

func t_sliders():
	var id := await guest("Anu")
	open_settings(core)
	await step(0.05)
	for i in 3:
		var k: String = ["volume_music", "volume_sfx", "volume_voice"][i]
		var before: int = core.settings()[k]
		for s in LENGTHS:
			for part in [[0.25, 0.25], [0.75, 0.75], [0.3, 0.8], [0.8, 0.2]]:
				var sliders := ui.find_children("*", "Slider", true, false).filter(func(x): return x.is_visible_in_tree())
				if not expect_eq(sliders.size(), 3, "volume sliders"):
					return done()
				await scroll_to(sliders[i])
				var r: Rect2 = sliders[i].get_global_rect()
				var at := func(x: float) -> Vector2: return Vector2(r.position.x + r.size.x * x, r.get_center().y)
				await hold_mouse(at.call(part[0]), at.call(part[1]), s)
				await step(0.02)
				expect_near(core.settings()[k], 100.0 * part[1], 8.0, "%s, %s from %d to %d %% of the slider in %.2f s" % [core.text("settings." + k),
					"clicked" if part[0] == part[1] else "dragged", roundi(100.0 * part[0]), roundi(100.0 * part[1]), s])
		core.set_setting(k, before)
	core.close_settings()
	await remove_guest(id)
	return done()


## Clicks the only field of a screen, for every length, and types.
func _type_after_click(where: String, typed: String) -> void:
	for s in LENGTHS:
		var f := field(where)
		if f == null:
			return
		tree().root.gui_release_focus()
		f.text = ""
		await click(f, s)
		for i in typed.length():
			await press_key(KEY_NONE, typed.unicode_at(i))
		f = field(where)
		if f != null:
			expect_eq(f.text, typed, "%s: the field after a click of %.2f s and typing" % [where, s])


func t_fields():
	var id := await guest("Anu", {}, "7-9", false)
	await _type_after_click("naming a horse", "Öö")
	name_horses(core)
	core.select_horse(horse_of_type(core, "horse")["id"])
	refill(core)
	await step(0.05)
	core.open_parent_gate()
	await step(0.05)
	await _type_after_click("parent gate", "42")
	core.answer_parent_gate("")
	if not (await _at_gate("the gate")).is_empty():
		core.skip_explanation()
		await step(0.05)
		await _type_after_click("gate", "42")
		solve(core)
	await remove_guest(id)
	core.pause()
	core.pause_select("switch_player")
	if expect(core.begin_new_profile(), "no new player possible"):
		await steps(0.1, 0.05)
		await _type_after_click("new player", "Öö")
	close_game()      # the half-made player has no way back
	return done()


# ---------------------------------------------------------------- walking on

func _place() -> Vector2:
	return flat(world.player().global_position)


## The character walks with the next key press, without anything else being pressed first.
func _walks(who: String, device: String, way: String) -> void:
	var from := _place()
	_hold(device, way, true)
	for e in _events_of(device, way, true):
		send(e)      # the interface hears of the key too, as in the game
	await steps(0.5)
	_hold(device, way, false)
	for e in _events_of(device, way, false):
		send(e)
	expect(_place().distance_to(from) > 0.5, "%s: 0.2 s later %s (%s) moves the character by only %.2f m" % [who, device, way, _place().distance_to(from)])
	await steps(0.3, 0.05)


func t_walk_on():
	var id := await guest("Anu", {}, "5-6")
	var turn := 0
	var ways := [["arrows", "right"], ["WASD", "left"], ["arrows", "down"], ["WASD", "down"], ["arrows", "left"], ["WASD", "right"], ["arrows", "up"], ["WASD", "up"]]
	for what in ["stall.switch_horse", "stall.feed", "food.hay", "common.back", "stall.treats", "food.carrot", "common.back", "care.water", "stall.cabinet",
			"the edge of the panel", "the farm itself", "the farm itself, after Tab"]:
		var s: float = LENGTHS[turn % 4]
		var who := "%s clicked for %.2f s" % [core.text(what) if texts().has(what) else what, s]
		world.debug_place_player(YARD)
		await steps(0.1, 0.05)
		var before := [core.selected_horse(), core.bars().duplicate(), words()]
		if texts().has(what):
			var all := named(what)
			if not expect(not all.is_empty(), "there is no button \"%s\"; the buttons are %s" % [core.text(what), buttons().map(name_of)]):
				break
			await click(all[0], s)
			expect([core.selected_horse(), core.bars(), words()] != before, "%s: nothing happens" % who)
		else:
			if what.ends_with("Tab"):
				await _press("keyboard", "menu")
				expect(_focus() != null, "Tab does not lead into the menu")
			var r: Rect2 = ui.menu_panel().get_global_rect()
			var at := Vector2(r.position.x + 8.0, r.get_center().y) if what.contains("panel") else Vector2(1400, 600)
			await hold_mouse(at, at, s)
			await step(0.02)
			await step(0.02)
		expect_eq(core.screen(), "farm", "%s: the screen" % who)
		await steps(0.15)      # with the two steps above 0.2 s
		await _walks(who, ways[turn % 8][0], ways[turn % 8][1])
		turn += 1
	for place in ["paddock", "stall"]:      # the next test finds the character at its usual place
		core.travel_to(place)
		_until_location(place)
	await remove_guest(id)
	return done()
