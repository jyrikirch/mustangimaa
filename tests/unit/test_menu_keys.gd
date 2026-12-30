extends RefCounted
## What keys, the stick and the menus do together (FR-013 AC-2, FR-018 AC-3, FR-012, NFR-003): with real events through the
## viewport, as in test_input_focus.gd.

const H = preload("res://tests/unit/scene_helpers.gd")
const Ui = preload("res://src/game/ui.gd")
const Main = preload("res://src/game/main.gd")
const Mathprog = preload("res://src/core/math_progress.gd")


func _ui(t, c) -> CanvasLayer:
	var ui: CanvasLayer = Ui.new()
	t.root.add_child(ui)
	ui.setup(c)
	ui.refresh(0.016)
	return ui


func _done(ui: CanvasLayer) -> void:
	ui.get_parent().remove_child(ui)
	ui.free()


func _names(ui) -> Array:
	return ui.menu_panel().find_children("*", "BaseButton", true, false).map(func(b): return str(b.get_meta("fid", "")))


func _field(ui) -> LineEdit:
	return ui.menu_panel().find_children("*", "LineEdit", true, false)[0]


func _letter(t, code: Key, letter: String, echo := false) -> void:
	for down in [true, false]:
		var e := H.key(code, down)
		e.unicode = letter.unicode_at(0)
		e.echo = echo and down
		t.root.push_input(e)


func _at_gate(c) -> void:
	c.lead_horse_to("paddock")
	H.wait_until(c, func(): return c.location() == "paddock")
	c.lead_horse_to("arena")


func test_e_skips_an_explanation_and_is_a_letter_otherwise(t) -> void:
	var c = H.core_with_profile("skip", "7-9")
	_at_gate(c)
	var ui := _ui(t, c)
	t.check(c.speaking() == ["explain.gate"], "the gate is explained")
	_field(ui).grab_focus()
	var down := H.key(KEY_E, true)
	down.unicode = "e".unicode_at(0)
	t.root.push_input(down)
	var held := H.key(KEY_E, true)      # the key is held a little: Windows sends it again and again
	held.unicode = "e".unicode_at(0)
	held.echo = true
	ui.refresh(0.016)
	t.root.push_input(held)
	t.root.push_input(H.key(KEY_E, false))
	t.check(not c.speaking().has("explain.gate"), "E skips it (%s)" % [c.speaking()])
	t.check(_field(ui).text == "", "and writes nothing (\"%s\")" % _field(ui).text)
	_letter(t, KEY_E, "e")
	t.check(_field(ui).text == "e", "afterwards E is a letter again (\"%s\")" % _field(ui).text)
	_done(ui)


func test_a_new_answer_can_be_typed_after_a_wrong_one(t) -> void:
	var c = H.core_with_profile("again", "7-9")
	_at_gate(c)
	c.skip_explanation()
	var ui := _ui(t, c)
	_field(ui).grab_focus()
	_letter(t, KEY_X, "x")
	for down in [true, false]:
		t.root.push_input(H.key(KEY_ENTER, down))
	_letter(t, KEY_7, "7")
	t.check(_field(ui).text == "7", "the field takes the next answer at once (\"%s\")" % _field(ui).text)
	_done(ui)


func test_one_push_of_the_stick_is_one_step_of_speed(t) -> void:
	var c = H.core_with_profile("stick", "7-9")
	t.check(H.mounted_in_arena(c) and c.start_course("pony"), "on the course")
	var m = Main.new()
	m.core = c
	var push := func(values: Array):
		for v in values:
			var e := InputEventJoypadMotion.new()
			e.axis = JOY_AXIS_LEFT_Y
			e.axis_value = v
			m._unhandled_input(e)
	push.call([-0.2, -0.5, -0.45, -0.6, -1.0, -0.9, -1.0])
	t.check(c.ride_state()["gait"] == "walk", "one push, one step (%s)" % c.ride_state()["gait"])
	push.call([-0.4, -0.35, -0.55, -1.0])
	t.check(c.ride_state()["gait"] == "walk", "not let go yet (%s)" % c.ride_state()["gait"])
	push.call([-0.1, 0.0, -0.8])
	t.check(c.ride_state()["gait"] == "trot", "the second push (%s)" % c.ride_state()["gait"])
	push.call([0.0, 0.9])
	t.check(c.ride_state()["gait"] == "walk", "and back (%s)" % c.ride_state()["gait"])
	m.free()


func test_a_turn_ends_with_the_pause(t) -> void:
	var c = H.core_with_profile("turn", "7-9")
	t.check(H.mounted_in_arena(c) and c.start_course("pony"), "on the course")
	c.ride_input("right", true)
	c.advance(0.2)
	c.pause()
	c.pause_select("continue")
	var from: float = c.ride_state()["heading"]
	c.advance(0.5)
	t.check(is_equal_approx(from, c.ride_state()["heading"]), "a key let go in the pause menu does not turn the horse for ever")


func test_on_the_way_there_are_no_stable_buttons(t) -> void:
	var c = H.core_with_profile("way")
	var ui := _ui(t, c)
	t.check(_names(ui).any(func(n): return n.begins_with("care.brush")), "in the stable there are")
	c.lead_horse_to("paddock")
	ui.refresh(0.016)
	t.check(not _names(ui).any(func(n): return n.begins_with("care.") or n.begins_with("stall.")), "on the way: %s" % [_names(ui)])
	_done(ui)


func test_the_new_player_form_has_a_way_back(t) -> void:
	var c = H.core_with_profile("back")
	c.pause()
	c.pause_select("switch_player")
	var ui := _ui(t, c)
	c.begin_new_profile()
	ui.refresh(0.016)
	t.check(_names(ui).any(func(n): return n.begins_with("common.back")), "with a player there is one")
	c.cancel_new_profile()
	t.check(c.screen() == "start", "it leads to the start screen")
	_done(ui)


## CODE-33, UX-13: an explanation or a praise in the letters of one player does not go on over the start screen.
func test_nothing_said_to_one_player_goes_on_for_the_next(t) -> void:
	var c = H.core_with_profile("leave")
	var ui := _ui(t, c)
	c.begin_care("brush")
	t.check(c.speaking() == ["explain.care"], "care is explained (%s)" % [c.speaking()])
	ui.refresh(0.016)
	ui.praise("praise.1")
	ui.refresh(0.016)
	t.check(ui._overlay._toast.visible, "the praise is shown")
	c.pause()
	c.pause_select("switch_player")
	ui.refresh(0.016)
	t.check(c.speaking().is_empty(), "the explanation is silent (%s)" % [c.speaking()])
	t.check(not ui._overlay._toast.visible, "the praise is gone")
	t.check(not ui._overlay.explaining(), "and so is the box, so E is a letter again")
	_done(ui)


## UX-36: a child who reads the clock right and writes only the digits has answered right.
func test_a_time_may_be_written_without_the_colon(t) -> void:
	var clock := {"kind": "clock"}
	for s in {"345": [3, 45], "3:45": [3, 45], "3.45": [3, 45], "3 45": [3, 45], "1015": [10, 15], "12:00": [12, 0]}:
		var want: Array = {"345": [3, 45], "3:45": [3, 45], "3.45": [3, 45], "3 45": [3, 45], "1015": [10, 15], "12:00": [12, 0]}[s]
		var got = Mathprog.parse_typed(s, clock)
		t.check(got is Dictionary and [got["h"], got["m"]] == want, "\"%s\" is %s" % [s, got])
	for s in ["3", "45", "abc", "12345"]:
		t.check(Mathprog.parse_typed(s, clock) == null, "\"%s\" is no time" % s)


func test_another_player_does_not_find_an_open_panel(t) -> void:      # CODE-28
	var c = H.core_with_profile("panel")
	var ui := _ui(t, c)
	ui._open_panel("food")
	t.check(_names(ui).any(func(n): return n.begins_with("food.hay")), "the food is open")
	c.pause()
	ui.refresh(0.016)
	c.pause_select("switch_player")
	ui.refresh(0.016)
	c.select_profile(c.start_screen()["profiles"][0]["id"])
	ui.refresh(0.016)
	t.check(not _names(ui).any(func(n): return n.begins_with("food.hay")), "the stable starts with its own buttons")
	_done(ui)
