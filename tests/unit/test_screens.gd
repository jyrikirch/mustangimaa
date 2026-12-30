extends RefCounted
## What the screens show and how they are left (iteration 10): long messages (UX-39), the player on the delete question (UX-40),
## written task sentences (UX-41), the way out of the settings (UX-42), their height (UX-43) and the tiles of the stable.

const H = preload("res://tests/unit/scene_helpers.gd")
const Ui = preload("res://src/game/ui.gd")
const Main = preload("res://src/game/main.gd")
const Gate = preload("res://src/game/ui_gate.gd")
const Texts = preload("res://src/core/texts.gd")
const Pictures = preload("res://src/tools/pictures.gd")


func _ui(t, c) -> CanvasLayer:
	t.root.size = Vector2i(1920, 1080)
	var ui: CanvasLayer = Ui.new()
	t.root.add_child(ui)
	ui.setup(c)
	await _lay_out(ui)
	return ui


## Godot lays a screen out over some frames.
func _lay_out(ui: CanvasLayer) -> void:
	for i in 4:
		ui.refresh(0.016)
		await ui.get_tree().process_frame


func _done(ui: CanvasLayer) -> void:
	ui.get_parent().remove_child(ui)
	ui.free()


func _open_settings(c) -> void:
	var g: Dictionary = c.open_parent_gate()
	c.answer_parent_gate(str(int(g["a"]) * int(g["b"])))


func _labels(ui) -> Array:
	return ui.menu_panel().find_children("*", "Label", true, false).map(func(l): return l.text)


func test_the_first_long_message_is_a_strip_and_no_sheet(t) -> void:
	for letters in ["lower", "upper", "cursive"]:
		var c = H.core_with_profile("toast_" + letters)
		c._cur["letter_case"] = letters
		var ui: CanvasLayer = await _ui(t, c)
		var toast: Label = ui._overlay._toast
		ui.toast("msg.too_many_treats")
		ui.refresh(0.016)
		t.check(toast.visible and toast.size.y < 200.0, "%s: the first message is %s pixels" % [letters, toast.size])
		t.check(toast.position.x >= ui.side_room() and toast.position.x + toast.size.x <= 1920.0, "%s: it stands beside the menu" % letters)
		var high := []
		for key: String in Texts.all():
			if key.begins_with("num.") or key == "settings.rikutud":      # numbers, and a note that is never a message
				continue
			ui._overlay.message(c.text(key))
			if toast.size.y >= 200.0:
				high.append("%s %s" % [key, toast.size])
			ui._overlay.message("x")
			t.check(toast.size.x < 120.0 and toast.size.y < 80.0, "after %s a short message is small again (%s)" % [key, toast.size])
		t.check(high.is_empty(), "%s: too high: %s" % [letters, high])
		_done(ui)


func test_the_delete_question_names_the_player(t) -> void:
	var c = H.core_with_profile("delete")
	c.pause()
	c.pause_select("switch_player")
	c.begin_new_profile()
	c.create_profile({"name": "Kusti", "gender": "boy", "face": "face4", "age_group": "7-9", "letter_case": "upper", "read_aloud": false})
	for id in c.horses_needing_name():
		c.name_horse(id, c.suggested_horse_name(id))
	_open_settings(c)
	var ui: CanvasLayer = await _ui(t, c)
	t.check(c.player_to_delete().is_empty(), "nobody is to be deleted yet")
	for p in c.math_overview():
		c.request_delete_profile(p["profile_id"])
		await _lay_out(ui)
		t.check(_labels(ui).has(p["name"].to_upper()), "the question names %s (%s)" % [p["name"], _labels(ui)])
		var face := "girl_face1" if p["name"] == "Mia" else "boy_face4"
		var seen: Array = ui.menu_panel().find_children("*", "TextureRect", true, false).filter(func(r): return r.texture != null).map(func(r): return r.texture.resource_path)
		t.check(seen.any(func(s): return s.ends_with(face + ".svg")), "and shows the face (%s)" % [seen])
		c.cancel_delete()
		await _lay_out(ui)
	_done(ui)


func test_escape_and_gamepad_b_leave_the_settings(t) -> void:
	for press in [H.key(KEY_ESCAPE, true), H.pad(JOY_BUTTON_B, true)]:
		var c = H.core_with_profile("leave_settings")
		var m = Main.new()
		m.core = c
		_open_settings(c)
		c.request_delete_profile(c.math_overview()[0]["profile_id"])
		m._unhandled_input(press)
		t.check(c.screen() == "settings" and c.math_overview().size() == 1, "%s says no to the question (%s)" % [press.as_text(), c.screen()])
		m._unhandled_input(press)
		t.check(c.screen() == "farm", "%s closes the settings (%s)" % [press.as_text(), c.screen()])
		m.free()


func test_the_settings_of_one_player_do_not_scroll(t) -> void:
	for letters in ["lower", "upper", "cursive"]:
		for folder in ["E:/save", "C:/Users/Lapsevanem/Documents/Mustangimaa/save", "C:/Users/Lapsevanem/AppData/Local/Temp/mustangimaa-26444-1234567/save"]:
			var c = H.core_with_profile("fits")
			c._cur["letter_case"] = letters
			c._save_dir = folder
			_open_settings(c)
			var ui: CanvasLayer = await _ui(t, c)
			var need: float = ui._pad.get_combined_minimum_size().y
			t.check(need > 700.0 and need <= ui._scroll.size.y + 0.5, "%s, %s: %d pixels in %d" % [letters, folder, need, ui._scroll.size.y])
			_done(ui)


func test_task_sentences_end_with_their_marks(t) -> void:
	var c = H.core_with_profile("marks", "13+")
	for case in [
			[["num.8", "op.times", "num.9", "word.equals", "task.how_much"], "8 × 9 = ?"],
			[["task.count.apple"], "Mitu õuna sa näed?"],
			[["task.shape", "shape.star"], "Leia sama kujund: täht."],
			[["task.fraction.2", "num.18"], "Kui palju on pool arvust 18?"],
			[["task.percent_of", "num.20", "word.percent", "word.of_number", "num.60"], "Kui palju on 20 protsenti arvust 60?"],
			[["task.units.how_many", "unit.m", "word.is", "num.500", "unit.cm"], "Mitu meetrit on 500 sentimeetrit?"],
			[["task.price", "num.40", "word.euros", "task.discount", "num.10", "word.percent", "task.new_price"],
				"Asi maksab 40 eurot. Allahindlus on 10 protsenti. Mis on uus hind eurodes?"],
			[["word.x", "op.plus", "num.5", "word.equals", "num.12", "task.find_x"], "x + 5 = 12. Leia iks!"]]:
		var line := Gate.sentences(c, case[0])
		t.check(line == case[1], "\"%s\" instead of \"%s\"" % [line, case[1]])


## Both buttons of a pair: the pictures level, and at least 11 pixels above and below what is on them. The panel still needs no
## scrolling, also with a long name of the horse.
func test_the_tiles_of_a_pair_have_the_same_margin(t) -> void:
	for letters in ["lower", "upper", "cursive"]:
		var c = H.core_with_profile("tiles", "5-6")
		c._cur["letter_case"] = letters
		c._horse(c.selected_horse())["name"] = "Wilhelmiina Mummi MW"
		var ui: CanvasLayer = await _ui(t, c)
		for panel in ["", "food", "treats"]:
			if panel != "":
				ui._open_panel(panel)
				await _lay_out(ui)
			var need: float = ui._pad.get_combined_minimum_size().y
			t.check(need <= ui._scroll.size.y + 0.5, "%s, \"%s\": %d pixels in %d" % [letters, panel, need, ui._scroll.size.y])
			var grid: GridContainer = ui.menu_panel().find_children("*", "GridContainer", true, false).filter(func(g): return not g.is_queued_for_deletion())[0]
			for i in range(0, grid.get_child_count(), 2):
				var edges := grid.get_children().slice(i, i + 2).map(func(b):
					var picture: Control = b.get_child(0).get_child(0)
					var name: Control = b.get_child(0).get_child(1)
					var box: Rect2 = b.get_global_rect()
					return [picture.get_global_rect().position.y - box.position.y, box.end.y - name.get_global_rect().end.y])
				t.check(edges[0] == edges[1] and edges[0].min() >= 11.0,"%s, \"%s\", row %d: margins %s" % [letters, panel, i / 2, edges])
		_done(ui)


## CODE-39: the picture command notices that a set-up did not bring the game to where the picture is taken.
func test_a_picture_of_the_wrong_screen_is_a_fault(t) -> void:
	var c = H.core_with_profile("pictures")
	for p in Pictures.PICTURES:
		var fits: bool = not Pictures.SCREEN.has(p[0])
		t.check((Pictures.set_up_fault(p[0], c) == "") == fits, "%s on the farm: \"%s\"" % [p[0], Pictures.set_up_fault(p[0], c)])
	_open_settings(c)
	t.check(Pictures.set_up_fault("settings", c) == "", "the settings are open")
