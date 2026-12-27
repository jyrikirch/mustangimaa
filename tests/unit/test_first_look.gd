extends RefCounted
## What only shows for a moment or only under the mouse (iteration 11): the height of a card in its very first picture, the names
## under the mouse, and nothing in the engine's own look.

const H = preload("res://tests/unit/scene_helpers.gd")
const Ui = preload("res://src/game/ui.gd")
const Style = preload("res://src/game/ui_style.gd")

var _seen := 0


## Goes through every screen and calls look(ui, name) right after each has been built, before Godot has drawn a frame.
func _walk(t, letters: String, look: Callable) -> void:
	t.root.size = Vector2i(1920, 1080)
	var c = H.core_with_profile("first_" + letters, "7-9")
	c._cur["letter_case"] = letters
	c._cur["awards"] = [{"type": "medal", "course": "pony", "tier": "gold"}, {"type": "trophy", "course": "", "tier": ""}]
	var ui: CanvasLayer = Ui.new()
	t.root.add_child(ui)
	ui.setup(c)
	var show := func(what: String):
		ui.refresh(0.0)
		_seen += 1
		await look.call(ui, "%s, %s" % [what, letters])
	await show.call("stable")
	for panel in ["food", "treats", "cabinet"]:
		ui._open_panel(panel)
		await show.call(panel)
	ui._close_panel()
	c.begin_care("brush")
	await show.call("care with its explanation")
	c.skip_explanation()
	c.travel_to("stall")
	var names: Array = c._cur["horses"].map(func(h): return h["name"])
	for h in c._cur["horses"]:
		h["name"] = ""
	await show.call("naming")
	ui._form["error"] = "name.invalid_chars"
	ui._rebuild(true)
	await show.call("naming with an error")
	for i in names.size():
		c._cur["horses"][i]["name"] = names[i]
	ui._form = {}
	c.pause()
	await show.call("pause")
	c.pause_select("continue")
	var g: Dictionary = c.open_parent_gate()
	await show.call("parent gate")
	g = c.open_parent_gate()
	c.answer_parent_gate(str(int(g["a"]) * int(g["b"])))
	await show.call("settings")
	c.request_delete_profile(c.profile()["id"])
	await show.call("delete question")
	c.cancel_delete()
	c.close_settings()
	c._screen = "reminder"
	await show.call("reminder")
	c._screen = "farm"
	c.lead_horse_to("paddock")
	await show.call("on the way")
	H.wait_until(c, func(): return c.location() == "paddock")
	await show.call("paddock")
	c.lead_horse_to("arena")
	for age in ["3-4", "5-6", "7-9", "10-12", "13+"]:
		c._cur["age_group"] = age
		for stage in range(1, c.stage_count(age) + 1):
			c._gate["task"] = c.generate_task(age, stage)
			ui._form = {}
			ui._rebuild()
			await show.call("gate %s, %d" % [age, stage])
	c._gate["task"]["hint"] = true
	ui._form["solution"] = true
	ui._rebuild(true)
	await show.call("gate with hint and solution")
	c.pause()
	c.pause_select("switch_player")
	await show.call("start")
	c.begin_new_profile()
	await show.call("new player")
	ui._form_error("name", "name.empty")
	await show.call("new player with an error")
	ui.get_parent().remove_child(ui)
	ui.free()


func test_a_card_has_its_size_from_the_first_picture_on(t) -> void:
	for letters in ["lower", "upper", "cursive"]:
		await _walk(t, letters, func(ui, what):
			var first: Rect2 = ui._panel.get_rect()
			var box: Rect2 = ui._overlay._box.get_rect() if ui._overlay._box != null else Rect2()
			for i in 4:
				await t.process_frame
				ui.refresh(0.0)
			var last: Rect2 = ui._panel.get_rect()
			t.check(first.is_equal_approx(last), "%s: the card is first %s and then %s" % [what, first, last])
			if ui._overlay._box != null:
				t.check(box.is_equal_approx(ui._overlay._box.get_rect()), "%s: the explanation is first %s and then %s" % [what, box, ui._overlay._box.get_rect()]))
	t.check(_seen > 100, "only %d screens were looked at" % _seen)


func test_a_name_under_the_mouse_never_repeats_the_button(t) -> void:
	var pictures := [0]
	await _walk(t, "lower", func(ui, what):
		for b: BaseButton in ui.find_children("*", "BaseButton", true, false):
			if not b.is_visible_in_tree() or b.is_queued_for_deletion():
				continue
			var written: Array = b.find_children("*", "Label", true, false).map(func(l): return l.text)
			if b is Button and b.text != "":
				written.append(b.text)
			if b.tooltip_text != "":
				pictures[0] += 1
				t.check(written.is_empty(), "%s: \"%s\" stands on the button %s already" % [what, b.tooltip_text, written])
				t.check(b.get_tooltip() == "", "%s: Godot draws a tooltip of its own on \"%s\"" % [what, b.tooltip_text])
				ui._overlay.hide_name()
				ui._overlay.show_name(b)
				var tag: Label = ui._overlay._name
				if b.has_meta("titled"):
					t.check(not tag.visible, "%s: the title of the faces stands above them already" % what)
				else:
					t.check(tag.visible and tag.text == b.tooltip_text, "%s: no name for \"%s\"" % [what, b.tooltip_text])
					t.check(not tag.get_global_rect().intersects(b.get_global_rect()), "%s: the name \"%s\" lies on its picture" % [what, tag.text])
					t.check(Rect2(0, 0, 1920, 1080).encloses(tag.get_global_rect()), "%s: the name \"%s\" leaves the screen" % [what, tag.text])
				ui._overlay.hide_name()
		for f: LineEdit in ui.find_children("*", "LineEdit", true, false):
			t.check(not f.context_menu_enabled and not f.drag_and_drop_selection_enabled, "%s: a field opens the engine's own menu" % what)
			t.check(f.get_theme_constant("caret_width") >= 3, "%s: the text cursor is too thin" % what))
	t.check(pictures[0] > 10, "the buttons with only a picture still have their names (%d)" % pictures[0])


## A real mouse rests on the pause button, in all letter styles.
func test_the_name_under_the_mouse_is_airy_and_readable(t) -> void:
	for letters in ["lower", "upper", "cursive"]:
		t.root.size = Vector2i(1920, 1080)
		var c = H.core_with_profile("tip_" + letters)
		c._cur["letter_case"] = letters
		var ui: CanvasLayer = Ui.new()
		t.root.add_child(ui)
		ui.setup(c)
		for i in 3:
			ui.refresh(0.016)
			await t.process_frame
		var button: Button = ui.menu_panel().find_children("*", "Button", true, false).filter(func(b): return b.tooltip_text == c.text("pause.title"))[0]
		var at: Vector2 = button.get_global_rect().get_center()
		for step in [Vector2(-3, 0), Vector2.ZERO]:
			var move := InputEventMouseMotion.new()
			move.position = at + step
			move.global_position = move.position
			move.relative = Vector2(3, 0)
			t.root.push_input(move)
		var label: Label = ui._overlay._name
		t.check(not label.visible, "%s: the name does not come at once" % letters)
		await t.create_timer(1.2).timeout
		var box := label.get_theme_stylebox("normal") as StyleBoxFlat
		t.check(label.visible and label.text == c.text("pause.title"), "%s: it says \"%s\"" % [letters, label.text])
		t.check(t.root.find_children("*", "PopupPanel", true, false).is_empty(), "%s: Godot draws a tooltip of its own" % letters)
		t.check(box != null and box.bg_color == Color.WHITE and box.corner_radius_top_left >= 14, "%s: a white round card" % letters)
		t.check(label.get_theme_color("font_color") == Style.INK and label.get_theme_font_size("font_size") >= 24, "%s: large dark letters" % letters)
		t.check(label.get_theme_font("font").resource_path == c.font_path(letters), "%s: in the player's letters" % letters)
		var away := InputEventMouseMotion.new()
		away.position = Vector2(1200, 900)
		away.global_position = away.position
		t.root.push_input(away)
		t.check(not label.visible, "%s: it goes when the mouse goes" % letters)
		ui.get_parent().remove_child(ui)
		ui.free()
