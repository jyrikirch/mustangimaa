extends RefCounted
## The task on the paddock gate (FR-009 to FR-012): the question, its pictures, the hint and the answers.

const Texts = preload("res://src/core/texts.gd")
const Pictures = preload("res://src/game/ui_task_pictures.gd")
const SYMBOLS := {"op.plus": "+", "op.minus": "−", "op.times": "×", "op.divided": ":", "word.equals": "="}
const ANSWER := 176             # pixels of an answer picture; the dots must be easy to see for a three-year-old
const CLOCK := 210.0


static func build(ui, core) -> void:
	var t: Dictionary = core.current_task()
	var head: HFlowContainer = ui.row()
	ui.title("gate.title")
	ui.speaker(t["speech"], head)
	ui.plain(_line(core, t["speech"]))
	match t["kind"]:
		"clock":      # FR-010: a clock with hands
			_clock_face(ui, ui.picture(Pictures.clock(t["answer"]["h"], t["answer"]["m"], t["hint"]), ui.row(), Vector2.ONE * CLOCK))
		"shape":      # the shape to find, so the task can be solved without reading (FR-010 AC-3)
			ui.picture(load(ui.ICON % ("shapes/" + t["answer"])), ui.row(), Vector2.ONE * 128.0)
	for i in t["item_groups"].size():
		var items: HFlowContainer = ui.row()
		for n in int(t["item_groups"][i]):
			ui.picture(load(ui.ICON % ("items/" + str(t["item"]))), items)
	if t["hint"]:
		ui.label("gate.hint_picture")
		var lines := Pictures.hint(t)
		var dots := 110.0 if lines.all(func(l): return l.size() <= 4) else 74.0
		for line in lines:
			_hint_row(ui, core, line, dots)
	var r: HFlowContainer = ui.row()
	for i in t["choices"].size():
		var idx: int = i
		var b: Button = ui.button("", func(): _show_answer(ui, core.answer_choice(idx)), "", r, answer_name(t["choices"][i]))
		b.set_meta("fid", "answer|%d" % i)
		if i < t["choice_pictures"].size():
			b.icon = load(t["choice_pictures"][i])
			b.add_theme_constant_override("icon_max_width", ANSWER)
		else:
			b.text = _answer_text(t["choices"][i])
	if t["input_mode"] != "choice3":
		ui.label("gate.type_hint")
		var typed: LineEdit = ui.text_field("gate.type_hint")
		typed.custom_minimum_size.x = 300
		typed.text_submitted.connect(func(s): _show_answer(ui, core.answer_typed(s)))
	if ui._form.has("solution"):
		ui.plain(_line(core, ui._form["solution"]))


## The hours on the clock face; the picture itself has only lines, because fonts belong to the menus.
static func _clock_face(ui, face: TextureRect) -> void:
	for h in range(1, 13):
		var l: Label = ui.plain(str(h), face)
		l.add_theme_font_size_override("font_size", 24)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(40, 34)
		l.position = Vector2.ONE * CLOCK / 2.0 + Vector2.UP.rotated(deg_to_rad(h * 30.0)) * CLOCK * 0.345 - l.size / 2.0


## dots: the size of a picture with dots.
static func _hint_row(ui, core, line: Array, dots: float) -> void:
	var r: HFlowContainer = ui.row()
	r.add_theme_constant_override("h_separation", 3)
	for part in line:
		var both := VBoxContainer.new()
		both.alignment = BoxContainer.ALIGNMENT_CENTER
		both.add_theme_constant_override("separation", 0)
		r.add_child(both)
		if part["picture"] != null:
			var strip: bool = part["picture"] is ImageTexture
			ui.picture(part["picture"], both, part["picture"].get_size() if strip else Vector2.ONE * dots)
		if part["text"] != "":
			var l: Label = ui.plain(core.format_case(part["text"], core.profile()["letter_case"]), both)
			l.add_theme_font_size_override("font_size", 24 if part["picture"] != null else 48)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


static func _line(core, keys: Array) -> String:
	return " ".join(keys.map(func(k): return k.substr(4) if k.begins_with("num.") else SYMBOLS.get(k, core.text(k))))


## The spoken name of an answer: a whole number 0-1000 or a shape has its own voice line.
static func answer_name(v) -> String:
	if (v is int or (v is float and v == floorf(v))) and v >= 0 and v <= 1000:
		return "num.%d" % int(v)
	if v is String and Texts.has_key("shape." + v):
		return "shape." + v
	return ""


static func _answer_text(v) -> String:
	if v is Dictionary:
		return "%d:%02d" % [v["h"], v["m"]]
	return str(v).replace(".", ",")


static func _show_answer(ui, r: Dictionary) -> void:
	if r["gate_open"]:
		ui._form.erase("solution")
		return
	if r["hint_key"] != "":
		ui.toast(r["hint_key"])
	if r["show_solution"]:
		ui._form["solution"] = r["solution_steps"]
		ui.refresh(0.0, true)
