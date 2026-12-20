extends CanvasLayer
## Screens and menus. Every screen is rebuilt from the facade when the facade's screen changes; every text comes
## from the text keys (NFR-010) through core.text(). Buttons are focusable, so keyboard and gamepad work (NFR-003).

const Catalog = preload("res://src/core/catalog.gd")
const SettingsUi = preload("res://src/game/ui_settings.gd")
const ICON := "res://assets/ui/%s.svg"
const SYMBOLS := {"op.plus": "+", "op.minus": "−", "op.times": "×", "op.divided": ":", "word.equals": "="}

var core
var _root: Control
var _box: VBoxContainer
var _toast: Label
var _toast_left := 0.0
var _shown := ""
var _form := {}
var _bars := {}
var _ride_info: Label
var _care_info: Label
var _blink := 0.0


func setup(c) -> void:
	core = c
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_root)
	_toast = Label.new()
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.position.y = 30
	_toast.add_theme_font_size_override("font_size", 40)
	_toast.add_theme_color_override("font_outline_color", Color.BLACK)
	_toast.add_theme_constant_override("outline_size", 10)
	add_child(_toast)


## Rebuilds the screen when it changed; refreshes live values every frame.
func refresh(delta: float, force := false) -> void:
	var key := _screen_key()
	if key != _shown or force:
		_shown = key
		_rebuild()
	_live(delta)
	_toast_left -= delta
	_toast.visible = _toast_left > 0.0


func toast(key: String, params := {}) -> void:
	_toast.text = core.text(key, params)
	_toast.reset_size()
	_toast.position.x = (_root.size.x - _toast.size.x) / 2.0
	_toast_left = 4.0


func toast_text(s: String) -> void:
	_toast.text = s
	_toast.reset_size()
	_toast.position.x = (_root.size.x - _toast.size.x) / 2.0
	_toast_left = 5.0


func care_active() -> bool:
	return _form.get("care", false)


func care_progress(p: float) -> void:
	if _care_info != null:
		_care_info.text = "%s %d %%" % [core.text("care.stroke"), int(p * 100.0)]
	if p >= 1.0 or p <= 0.0:
		_form["care"] = false
		_rebuild()


func _screen_key() -> String:
	var s: String = core.screen()
	if s == "farm":
		return "farm/%s/%s/%s/%d" % [core.location(), core.selected_horse(), _form.get("panel", ""),
			core.horses_needing_name().size()]
	if s == "ride":
		return "ride/%s/%s" % [core.ride_state()["on_course"], not core.last_ride_result().is_empty()]
	return s


func _rebuild() -> void:
	for c in _root.get_children():
		c.queue_free()
	_bars = {}
	_ride_info = null
	_care_info = null
	_apply_font()
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT if _side_panel() else Control.PRESET_CENTER)
	_root.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(560, 0) if _side_panel() else Vector2(900, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 12)
	scroll.add_child(_box)
	match core.screen():
		"start": _start()
		"profile_create": _create()
		"farm": _farm()
		"gate": _gate()
		"ride": _ride()
		"pause": _menu("pause.title", core.pause_menu(), func(id): core.pause_select(id), "pause.")
		"parent_gate": _parent_gate()
		"settings": SettingsUi.build(self, core)
		"confirm_delete": _confirm()
		"reminder": _reminder()
	panel.reset_size()
	scroll.custom_minimum_size.y = minf(_box.get_combined_minimum_size().y + 10, _root.size.y - 80)
	panel.reset_size()
	panel.position = Vector2(30, (_root.size.y - panel.size.y) / 2) if _side_panel() \
		else (_root.size - panel.size) / 2
	_focus_first(_box)


func _side_panel() -> bool:
	return core.screen() in ["farm", "ride"]


func _apply_font() -> void:
	var p: Dictionary = core.profile()
	var theme := Theme.new()
	theme.default_font = load(core.font_path(p.get("letter_case", "lower")))
	theme.default_font_size = 34
	theme.set_constant("icon_max_width", "Button", 72)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.98, 0.95, 0.88, 0.92)
	panel.set_corner_radius_all(24)
	panel.set_content_margin_all(24)
	theme.set_stylebox("panel", "PanelContainer", panel)
	for state in ["normal", "hover", "pressed", "focus"]:
		var b := StyleBoxFlat.new()
		b.bg_color = {"normal": Color(0.36, 0.55, 0.30), "hover": Color(0.42, 0.63, 0.35),
			"pressed": Color(0.28, 0.45, 0.24), "focus": Color(0, 0, 0, 0)}[state]
		b.set_corner_radius_all(16)
		b.set_content_margin_all(12)
		if state == "focus":
			b.draw_center = false
			b.set_border_width_all(5)
			b.border_color = Color(1.0, 0.75, 0.1)
		theme.set_stylebox(state, "Button", b)
	theme.set_color("font_color", "Label", Color(0.2, 0.15, 0.1))
	theme.set_color("font_color", "Button", Color.WHITE)
	_root.theme = theme
	_toast.add_theme_font_override("font", theme.default_font)


func _focus_first(n: Node) -> bool:
	for c in n.get_children():
		if c is BaseButton or c is LineEdit:
			c.grab_focus()
			return true
		if _focus_first(c):
			return true
	return false


# ------------------------------------------------------------------ building blocks

func title(key: String) -> void:
	var l := label(key)
	l.add_theme_font_size_override("font_size", 48)


func label(key: String, params := {}) -> Label:
	return plain(core.text(key, params))


func plain(s: String, parent: Node = null) -> Label:
	var l := Label.new()
	l.text = s
	if parent == null:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # in a row the label keeps its own width
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	(parent if parent != null else _box).add_child(l)
	return l


func button(key: String, action: Callable, icon := "", parent: Node = null) -> Button:
	var b := Button.new()
	b.text = core.text(key) if key != "" else ""
	if icon != "":
		b.icon = load(ICON % icon)
		b.expand_icon = false
	b.custom_minimum_size = Vector2(96, 96) if key == "" else Vector2(0, 72)
	b.pressed.connect(action)
	(parent if parent != null else _box).add_child(b)
	return b


func row() -> HFlowContainer:
	var r := HFlowContainer.new()
	r.add_theme_constant_override("h_separation", 10)
	r.add_theme_constant_override("v_separation", 10)
	_box.add_child(r)
	return r


func speaker(keys: Array, parent: Node = null) -> void:
	button("", func(): _speak(keys), "speaker", parent)


func _speak(keys: Array) -> void:
	for k in keys:
		core.speak(k)


func _gear(parent: Node) -> void:
	button("", func(): core.open_parent_gate(), "gear", parent)


# ------------------------------------------------------------------ screens

func _start() -> void:
	var top := row()
	title("start.title")
	_gear(top)
	speaker(["start.title"], top)
	var s: Dictionary = core.start_screen()
	var r := row()
	for p in s["profiles"]:
		if p["readable"]:
			var id: String = p["id"]
			var b := button("", func(): core.select_profile(id), "faces/%s_%s" % [p["avatar"]["gender"], p["avatar"]["face"]], r)
			b.text = p["name"]
		else:
			plain(core.text(p["message_key"]), r)
	if s["new_player_button"]:
		button("start.new_player", func(): core.begin_new_profile())
	if s["message_key"] != "":
		label(s["message_key"])


func _create() -> void:
	if _form.get("for", "") != "create":
		_form = {"for": "create", "gender": "girl", "face": "face1", "age": "", "case": "lower", "read": null}
	var head := row()
	plain(core.text("create.name"), head)
	speaker(["create.name", "name.hint"], head)
	var name := LineEdit.new()
	name.text = _form.get("name", "")
	name.max_length = Catalog.NAME_MAX
	name.custom_minimum_size.x = 600
	name.text_changed.connect(func(t): _form["name"] = t)
	_box.add_child(name)
	label("name.hint")
	var err := plain(core.text(_form.get("error", "common.next")) if _form.has("error") else "")
	err.add_theme_color_override("font_color", Color(1, 0.8, 0.3))
	label("create.picture")
	var g := row()
	for gender in ["girl", "boy"]:
		var gg: String = gender
		var b := button("create." + gender, func(): _set_form("gender", gg), "", g)
		b.modulate = Color.WHITE if _form["gender"] == gender else Color(1, 1, 1, 0.55)
	var faces := row()
	for f in Catalog.face_ids():
		var ff: String = f
		var b := button("", func(): _set_form("face", ff), "faces/%s_%s" % [_form["gender"], f], faces)
		b.modulate = Color.WHITE if _form["face"] == f else Color(1, 1, 1, 0.45)
	_choices("create.age", core.age_groups().map(func(a): return a["id"]), "age", "age.")
	_choices("create.letters", core.letter_cases(), "case", "case.")
	label("create.read_aloud")
	var read := CheckButton.new()
	read.button_pressed = _form["read"] if _form["read"] != null else core.default_read_aloud(_form["age"])
	read.toggled.connect(func(on): _form["read"] = on)
	_box.add_child(read)
	button("create.start", _create_profile)


func _choices(title_key: String, ids: Array, field: String, prefix: String) -> void:
	label(title_key)
	var r := row()
	for id in ids:
		var v: String = id
		var b := button(prefix + v, func(): _set_form(field, v), "", r)
		b.modulate = Color.WHITE if _form[field] == v else Color(1, 1, 1, 0.55)


func _set_form(field: String, value) -> void:
	_form[field] = value
	_rebuild()


func _create_profile() -> void:
	var read = _form["read"] if _form["read"] != null else core.default_read_aloud(_form["age"])
	var check: Dictionary = core.validate_profile_name(_form.get("name", ""))
	if not check["ok"]:
		_form["error"] = check["message_key"]
		core.speak(check["message_key"])
		_rebuild()
		return
	if _form["age"] == "":
		_form["error"] = "create.age"
		_rebuild()
		return
	var r: Dictionary = core.create_profile({"name": _form["name"], "gender": _form["gender"], "face": _form["face"],
		"age_group": _form["age"], "letter_case": _form["case"], "read_aloud": read})
	if r["ok"]:
		_form = {}


func _farm() -> void:
	var need: Array = core.horses_needing_name()
	if not need.is_empty():
		_name_horse(need[0])
		return
	var top := row()
	_gear(top)
	button("", func(): core.pause(), "menu/continue", top)
	for b in Catalog.BARS:
		var r := row()
		var icon := TextureRect.new()
		icon.texture = load(ICON % ("bars/" + b))
		icon.custom_minimum_size = Vector2(48, 48)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.add_child(icon)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(320, 36)
		bar.show_percentage = false
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(0.36, 0.62, 0.30)
		fill.set_corner_radius_all(10)
		bar.add_theme_stylebox_override("fill", fill)
		r.add_child(bar)
		_bars[b] = bar
	var loc: String = core.location()
	label("place." + loc)
	if _form.get("panel", "") == "treats" or _form.get("panel", "") == "food":
		_food_panel(_form["panel"])
		return
	if loc == "stall":
		_stall_actions()
	if loc in Catalog.OUTSIDE_GATE:
		button("act.mount", func(): core.mount(), "helmet")
	label("farm.where_to_go")
	var places := row()
	for p in Catalog.PLACES:
		if p != loc and not (p in Catalog.OUTSIDE_GATE):
			var pp: String = p
			button("", func(): core.travel_to(pp), "places/" + p, places).tooltip_text = core.text("place." + p)
	for p in Catalog.PLACES:
		if p != loc:
			var pp: String = p
			if (p in Catalog.OUTSIDE_GATE) and loc != "paddock":
				continue
			button("act.lead." + p, func(): core.lead_horse_to(pp))


func _stall_actions() -> void:
	if _form.get("care", false):
		_care_info = label("care.stroke")
		return
	var care := row()
	for a in Catalog.CARE_ACTIONS:
		var aa: String = a
		button("", func(): _begin_care(aa), "care/" + a, care).tooltip_text = core.text("care." + a)
	button("", func(): core.fill_water(), "care/water", care).tooltip_text = core.text("care.water")
	var more := row()
	button("stall.feed", func(): _set_form("panel", "food"), "food/hay", more)
	button("stall.treats", func(): _set_form("panel", "treats"), "food/carrot", more)
	button("stall.switch_horse", _switch_horse, "", more)
	button("stall.cabinet", _cabinet, "awards/rosette", more)


func _begin_care(action: String) -> void:
	if core.begin_care(action):
		_form["care"] = true
		_rebuild()


func _food_panel(kind: String) -> void:
	var r := row()
	for item in (Catalog.FEEDS if kind == "food" else Catalog.TREATS):
		var it: String = item
		button("", func(): core.feed(it), "food/" + item, r).tooltip_text = core.text("food." + item)
	button("common.back", func(): _set_form("panel", ""))


func _switch_horse() -> void:
	for h in core.horses():
		if h["id"] != core.selected_horse():
			core.select_horse(h["id"])
			return


func _cabinet() -> void:
	var list: Array = core.awards()
	if list.is_empty():
		toast("cabinet.empty")
		core.speak("cabinet.empty")
		return
	toast_text(", ".join(list.map(func(a): return a["label"])))


func _name_horse(id: String) -> void:
	var h: Dictionary = core.horses().filter(func(x): return x["id"] == id)[0]
	var head := row()
	plain(core.text("horse.name_title") + " (" + core.text("horse." + h["type"]) + ")", head)
	speaker(["horse.name_title"], head)
	var suggestion: String = core.suggested_horse_name(id)
	var name := LineEdit.new()
	name.text = _form.get("horse_name", suggestion)
	name.max_length = Catalog.NAME_MAX
	name.text_changed.connect(func(t): _form["horse_name"] = t)
	_box.add_child(name)
	label("name.hint")
	if _form.has("error"):
		label(_form["error"])
	label("horse.coat_title")
	var coats := row()
	for c in core.coat_colors():
		var cid: String = c["id"]
		var b := button(c["name_key"], func(): core.set_coat(id, cid), "", coats)
		b.add_theme_color_override("font_color", Catalog.COAT_RGB[cid].lightened(0.2))
	button("common.done", func(): _finish_horse_name(id, suggestion))


func _finish_horse_name(id: String, suggestion: String) -> void:
	var r: Dictionary = core.name_horse(id, _form.get("horse_name", suggestion))
	_form.erase("horse_name")
	_form.erase("error")
	if not r["ok"]:
		_form["error"] = r["message_key"]
	_rebuild()


func _gate() -> void:
	var t: Dictionary = core.current_task()
	var head := row()
	title("gate.title")
	speaker(t["speech"], head)
	plain(" ".join(t["speech"].map(_show_word)))
	for i in t["item_groups"].size():
		var items := row()
		for n in int(t["item_groups"][i]):
			_icon("items/" + str(t["item"]), items)
	if t["hint"]:
		label("gate.hint_picture")
	var r := row()
	for i in t["choices"].size():
		var idx: int = i
		var b: Button
		if i < t["choice_pictures"].size():
			b = button("", func(): _show_answer(core.answer_choice(idx)), "", r)
			b.icon = load(t["choice_pictures"][i])
		else:
			b = button("", func(): _show_answer(core.answer_choice(idx)), "", r)
			b.text = _answer_text(t["choices"][i])
	if t["input_mode"] != "choice3":
		label("gate.type_hint")
		var typed := LineEdit.new()
		typed.custom_minimum_size.x = 300
		typed.text_submitted.connect(func(s): _show_answer(core.answer_typed(s)))
		_box.add_child(typed)
	if _form.has("solution"):
		plain(" ".join(_form["solution"].map(_show_word)))


func _show_answer(r: Dictionary) -> void:
	if r["gate_open"]:
		_form.erase("solution")
		return
	if r["hint_key"] != "":
		toast(r["hint_key"])
	if r["show_solution"]:
		_form["solution"] = r["solution_steps"]
		_rebuild()


func _show_word(key: String) -> String:
	if key.begins_with("num."):
		return key.substr(4)
	return SYMBOLS.get(key, core.text(key))


func _answer_text(v) -> String:
	if v is Dictionary:
		return "%d:%02d" % [v["h"], v["m"]]
	return str(v).replace(".", ",")


func _icon(name: String, parent: Node) -> void:
	var tex := TextureRect.new()
	tex.texture = load(ICON % name)
	tex.custom_minimum_size = Vector2(56, 56)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	parent.add_child(tex)


func _ride() -> void:
	var res: Dictionary = core.last_ride_result()
	var top := row()
	button("", func(): core.pause(), "menu/continue", top)
	if not res.is_empty() and not core.ride_state()["on_course"]:
		_result(res)
		return
	_ride_info = plain("")
	_ride_info.custom_minimum_size = Vector2(480, 56)
	if core.ride_state()["on_course"]:
		return
	for c in core.courses():
		if c["location"] == core.location():
			var id: String = c["id"]
			if core.course_unlocked(id):
				button("act.start." + id, func(): core.start_course(id))
			else:
				label("course.locked")
	button("act.dismount", func(): core.dismount())


func _result(res: Dictionary) -> void:
	title("result.title")
	label("ride.time")
	plain("%s %s" % [res["time_text"], core.text("ride.seconds")])
	var stars := row()
	for s in ["time", "clean", "mood"]:
		_icon("star" if res["stars"][s] else "star_empty", stars)
		plain(core.text("result.star." + s), stars)
	var course: String = res["course"]
	button("result.again", func(): core.start_course(course))
	button("act.dismount", func(): core.dismount())


func _menu(title_key: String, items: Array, action: Callable, prefix: String) -> void:
	title(title_key)
	for it in items:
		var id: String = it["id"]
		var b := button(prefix + id, func(): action.call(id))
		if it.has("icon"):
			b.icon = load(it["icon"])


func _parent_gate() -> void:
	var task: Dictionary = core.open_parent_gate()
	title("parent.title")
	label("parent.question")
	plain("%d × %d = ?" % [task["a"], task["b"]])
	var answer := LineEdit.new()
	answer.custom_minimum_size.x = 300
	answer.secret = false
	_box.add_child(answer)
	answer.text_submitted.connect(func(s): core.answer_parent_gate(s))
	button("parent.ok", func(): core.answer_parent_gate(answer.text))
	button("common.back", func(): core.answer_parent_gate(""))
	label("settings.gate_note")


func _confirm() -> void:
	title("confirm.delete")
	button("confirm.no", func(): core.cancel_delete())
	button("confirm.yes", func(): core.confirm_delete())


func _reminder() -> void:
	var name: String = core.horses().filter(func(h): return h["id"] == core.selected_horse())[0]["name"]
	title("reminder.rest")
	_box.get_child(_box.get_child_count() - 1).text = core.text("reminder.rest", {"horse": name})
	button("reminder.end_game", func(): core.reminder_select("end_game"))
	button("reminder.continue", func(): core.reminder_select("continue"))


# ------------------------------------------------------------------ live values

func _live(delta: float) -> void:
	_blink += delta
	if not _bars.is_empty():
		var values: Dictionary = core.bars()
		for b in _bars:
			_bars[b].value = values.get(b, 0.0)
			var ind: Dictionary = core.bar_indicator(b)
			var on: bool = not ind["blinking"] or fmod(_blink * ind["blink_hz"], 1.0) < 0.5
			_bars[b].modulate = Color.WHITE if on else Color(1, 0.4, 0.4)
	if _ride_info != null:
		var rs: Dictionary = core.ride_state()
		if rs["on_course"]:
			var tenths := int(roundf(float(rs["elapsed"]) * 10.0))
			_ride_info.text = "%s %d,%d   %s %d" % [core.text("ride.time"), tenths / 10, tenths % 10,
				core.text("ride.faults"), rs["faults"]]
