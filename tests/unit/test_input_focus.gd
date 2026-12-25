extends RefCounted
## UX-18/UX-19 (FR-014, FR-013, NFR-003) and the farm walk mode (FR-004 AC-1): Space and gamepad A are both "jump"
## and "ui_accept", so a focused button must never take a jump press. These tests send real key and gamepad
## events through the viewport, as the game receives them.

const H = preload("res://tests/unit/scene_helpers.gd")
const Ui = preload("res://src/game/ui.gd")
const Main = preload("res://src/game/main.gd")


func _ui(t, c) -> CanvasLayer:
	var ui: CanvasLayer = Ui.new()
	t.root.add_child(ui)
	ui.setup(c)
	ui.refresh(0.016)
	return ui


func _main(c, ui):
	var m = Main.new()
	m.core = c
	m.ui = ui
	return m


func _done(ui: CanvasLayer, m = null) -> void:
	ui.get_parent().remove_child(ui)
	ui.free()
	if m != null:
		m.free()


func _focus(t) -> Control:
	return t.root.gui_get_focus_owner()


func _fid(t) -> String:
	var f := _focus(t)
	return "" if f == null else str(f.get_meta("fid", ""))


## A press and a release, through the viewport (GUI first) and then to main's unhandled-input routing.
func _tap(t, m, press: InputEvent, release: InputEvent) -> void:
	for e in [press, release]:
		t.root.push_input(e)
		if not t.root.is_input_handled():
			m._unhandled_input(e)


func test_jumping_on_the_ride_never_opens_the_pause_menu(t) -> void:
	var c = H.core_with_profile("ux18")
	t.check(H.mounted_in_arena(c), "mounted in the arena")
	var ui := _ui(t, c)
	var m = _main(c, ui)
	t.check(c.start_course("pony"), "the pony course started")
	ui.refresh(0.016)
	t.check(not _fid(t).begins_with("pause.title"), "the Pause button has no focus on the ride (focus: %s)" % _fid(t))
	var taps := 0
	for i in 36:
		if i % 2 == 0:
			_tap(t, m, H.key(KEY_SPACE, true), H.key(KEY_SPACE, false))
		else:
			_tap(t, m, H.pad(JOY_BUTTON_A, true), H.pad(JOY_BUTTON_A, false))
		c.advance(0.05)
		ui.refresh(0.05)
		if c.screen() != "ride":
			break
		taps += 1
	t.check(taps == 36, "18 Space and 18 gamepad A taps left the ride running (tap %d gave screen %s)" % [taps + 1, c.screen()])
	_tap(t, m, H.key(KEY_ESCAPE, true), H.key(KEY_ESCAPE, false))
	t.check(c.screen() == "pause", "Esc still pauses the ride")
	c.pause_select("continue")
	ui.refresh(0.016)
	_tap(t, m, H.pad(JOY_BUTTON_START, true), H.pad(JOY_BUTTON_START, false))
	t.check(c.screen() == "pause", "the gamepad menu button still pauses the ride")
	_done(ui, m)


func test_after_a_ride_the_focus_goes_to_a_result_action(t) -> void:
	var c = H.core_with_profile("ux19")
	t.check(H.mounted_in_arena(c), "mounted in the arena")
	var ui := _ui(t, c)
	var m = _main(c, ui)
	c.start_course("pony")
	ui.refresh(0.016)
	t.check(H.finish_ride(c), "the ride finished")
	ui.refresh(0.016)
	t.check(not c.last_ride_result().is_empty(), "a result is shown")
	# A jump pressed just as the ride ends lands on no button: it neither restarts nor pauses.
	_tap(t, m, H.key(KEY_SPACE, true), H.key(KEY_SPACE, false))
	t.check(c.screen() == "ride" and not c.ride_state()["on_course"], "a late jump press changed nothing")
	for i in 10:
		ui.refresh(0.1)
	t.check(_fid(t).begins_with("result.again"), "the first focus is 'Uuesti' after the result appears (focus: %s)" % _fid(t))
	_done(ui, m)


func test_space_while_brushing_does_not_open_a_menu(t) -> void:
	var c = H.core_with_profile("care")
	var ui := _ui(t, c)
	var m = _main(c, ui)
	t.check(c.location() == "stall", "in the stall")
	ui._begin_care("brush")
	t.check(ui.care_active(), "brushing started")
	t.check(_focus(t) == null, "no button holds the focus while brushing (focus: %s)" % _fid(t))
	for i in 5:
		_tap(t, m, H.key(KEY_SPACE, true), H.key(KEY_SPACE, false))
		ui.refresh(0.016)
	t.check(c.screen() == "farm", "Space brushed and opened no menu (screen %s)" % c.screen())
	_done(ui, m)


func test_the_farm_starts_in_walk_mode_and_the_menu_is_one_press_away(t) -> void:
	var c = H.core_with_profile("menu")
	var ui := _ui(t, c)
	var m = _main(c, ui)
	t.check(ui.has_method("walk_allowed"), "the UI says when the movement keys walk")
	if not ui.has_method("walk_allowed"):
		_done(ui, m)
		return
	t.check(_focus(t) == null and ui.walk_allowed(), "on the farm the movement keys walk (no menu focus)")
	_tap(t, m, H.pad(JOY_BUTTON_Y, true), H.pad(JOY_BUTTON_Y, false))
	t.check(_focus(t) != null and not ui.walk_allowed(), "gamepad Y moves the focus into the menu")
	_tap(t, m, H.pad(JOY_BUTTON_Y, true), H.pad(JOY_BUTTON_Y, false))
	t.check(_focus(t) == null and ui.walk_allowed(), "gamepad Y again goes back to walking")
	_tap(t, m, H.key(KEY_TAB, true), H.key(KEY_TAB, false))
	t.check(_focus(t) != null, "Tab moves the focus into the menu")
	_tap(t, m, H.key(KEY_W, true), H.key(KEY_W, false))
	t.check(_focus(t) == null and ui.walk_allowed(), "a WASD key leaves the menu and walks")
	_tap(t, m, H.key(KEY_TAB, true), H.key(KEY_TAB, false))
	_tap(t, m, H.pad(JOY_BUTTON_B, true), H.pad(JOY_BUTTON_B, false))
	t.check(_focus(t) == null, "gamepad B leaves the menu")
	c.travel_to("paddock")
	H.wait_until(c, func(): return c.location() == "paddock")
	ui.refresh(0.016)
	t.check(_focus(t) == null, "arriving at a place does not put the focus into the menu")
	_done(ui, m)
