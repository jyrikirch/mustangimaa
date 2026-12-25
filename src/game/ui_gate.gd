extends RefCounted
## The task on the paddock gate (FR-009 to FR-012): the question, its pictures, the hint, the solution and the answers.

const MathTasks = preload("res://src/core/math_tasks.gd")
const Mathprog = preload("res://src/core/math_progress.gd")
const Pictures = preload("res://src/game/ui_task_pictures.gd")
const SYMBOLS := {"op.plus": "+", "op.minus": "−", "op.times": "×", "op.divided": ":", "word.equals": "=", "word.x": "x"}
const ANSWER := 176             # pixels of an answer picture; the dots must be easy to see for a three-year-old
const CLOCK := 210.0


static func build(ui, core) -> void:
	var t: Dictionary = core.current_task()
	var solved: bool = ui._form.has("solution")
	var head: HFlowContainer = ui.row()
	ui.title("gate.title")
	ui.speaker(t["speech"] + (Mathprog.solution_steps(t) if solved else []), head)
	ui.plain(_line(core, t["speech"]))
	match t["kind"]:
		"clock":      # FR-010: a clock with hands, which also carries the hint
			if t["hint"]:
				ui.label("gate.hint_picture")
			_clock_face(ui, ui.picture(Pictures.clock(t["answer"]["h"], t["answer"]["m"], t["hint"] or solved), ui.row(), Vector2.ONE * CLOCK))
		"shape":      # the shape to find, so the task can be solved without reading (FR-010 AC-3)
			ui.picture(load(ui.ICON % ("shapes/" + t["answer"])), ui.row(), Vector2.ONE * 128.0)
	for i in t["item_groups"].size():
		var items: HFlowContainer = ui.row()
		for n in int(t["item_groups"][i]):
			ui.picture(load(ui.ICON % ("items/" + str(t["item"]))), items)
	if solved:      # above the answers and the hint, so it is in view at once
		_solution(ui, core, t)
	if t["hint"] and t["kind"] != "clock":
		ui.label("gate.hint_picture")
		var lines := Pictures.hint(t)
		var dots := 110.0 if lines.all(func(l): return l.size() <= 4) else 74.0
		for line in lines:
			_hint_row(ui, core, line, dots)
	var r: HFlowContainer = ui.row()
	for i in t["choices"].size():
		var idx: int = i
		var names := answer_names(t["choices"][i])
		var b: Button = ui.button("", func(): _show_answer(ui, core.answer_choice(idx)), "", r, names[0] if names.size() == 1 else "")
		if names.size() > 1:
			ui.voice(b, names)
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
		if t["kind"] == "clock":      # how a time is written, never the answer itself
			typed.placeholder_text = "3:45" if t["answer"] != {"h": 3, "m": 45} else "10:30"
		typed.text_submitted.connect(func(s): _show_answer(ui, core.answer_typed(s), typed))


## FR-012 AC-2: the way to the answer, one step on a line.
static func _solution(ui, core, t: Dictionary) -> void:
	for keys in Mathprog.solution_lines(t):
		var counting: bool = keys.all(func(k): return k.begins_with("num."))
		var text := ", ".join(keys.map(func(k): return k.substr(4))) if counting else _line(core, keys)
		if t["kind"] == "clock":
			text = "%s = %s" % [text, _answer_text(t["answer"])]
		ui.plain(text)


## The hours on the clock face; the picture itself has only lines, because fonts belong to the menus.
static func _clock_face(ui, face: TextureRect) -> void:
	for h in range(1, 13):
		var l: Label = ui.plain(str(h), face)
		l.add_theme_font_size_override("font_size", 24)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(40, 34)
		l.position = Vector2.ONE * CLOCK / 2.0 + Vector2.UP.rotated(deg_to_rad(h * 30.0)) * CLOCK * Pictures.HOURS_AT - l.size / 2.0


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
			var l: Label = ui.plain(ui.in_letters(part["text"]), both)
			l.add_theme_font_size_override("font_size", 24 if part["picture"] != null else 48)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Speech keys as a written text: signs for the words of a calculation, and digits for numbers. A large number is read in
## parts ("neli" + "tuhat") but written as one.
static func _line(core, keys: Array) -> String:
	var words := []
	var number := -1
	for k in keys:
		var part := int(k.substr(4)) if k.begins_with("num.") else -1
		if part == 1000 and number > 0:
			words[-1] = str(number * 1000)
		elif part >= 0 and number >= 1000:
			words[-1] = str(number + part)
		elif part >= 0:
			words.append(str(part))
		else:
			words.append(SYMBOLS.get(k, core.text(k)))
		number = int(words[-1]) if part >= 0 else -1
	return core.format_case(" ".join(words), core.profile()["letter_case"])


## The spoken name of an answer (FR-019 AC-2) as text keys: a shape, a time or a number, a large one in parts.
static func answer_names(v) -> Array:
	if v is Dictionary:
		return MathTasks.clock_speech(int(v["h"]), int(v["m"]))
	if v is String:
		return ["shape." + v]
	return MathTasks.number_speech(int(v))


static func _answer_text(v) -> String:
	if v is Dictionary:
		return "%d:%02d" % [v["h"], v["m"]]
	return str(v).replace(".", ",")


static func _show_answer(ui, r: Dictionary, typed: LineEdit = null) -> void:
	if r["hint_key"] != "":
		ui.toast(r["hint_key"])
	if r["hint_key"] == "gate.type_number" and typed != null:
		typed.clear()      # so the example of a time is seen again
	if r["show_solution"]:
		ui._form["solution"] = true
		ui.refresh(0.0, true)
