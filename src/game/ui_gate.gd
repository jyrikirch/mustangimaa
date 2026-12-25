extends RefCounted
## The task on the paddock gate (FR-009 to FR-012): the question, its pictures, the hint, the solution and the answers.

const MathTasks = preload("res://src/core/math_tasks.gd")
const Mathprog = preload("res://src/core/math_progress.gd")
const Pictures = preload("res://src/game/ui_task_pictures.gd")
const Style = preload("res://src/game/ui_style.gd")
const SYMBOLS := {"op.plus": "+", "op.minus": "−", "op.times": "×", "op.divided": ":", "word.equals": "=", "word.x": "x"}
const ASKING := ["task.fraction.", "task.percent_of", "task.units."]      # questions whose text key stops before the number
const ANSWER := 150.0           # pixels of an answer picture; the dots must be easy to see for a three-year-old
const CLOCK := 210.0


static func build(ui, core) -> void:
	var t: Dictionary = core.current_task()
	var solved: bool = ui._form.has("solution")
	ui.head(core.text("gate.title"), t["speech"] + (Mathprog.solution_steps(t) if solved else []))
	var question: Label = ui.plain(sentences(core, t["speech"]))
	question.theme_type_variation = "Sub"
	question.add_theme_font_size_override("font_size", 34)
	_things(ui, t, solved)
	if solved:      # above the answers and the hint, so it is in view at once
		_solution(ui, core, t)
	if t["hint"] and t["kind"] != "clock":
		ui.sub("gate.hint_picture")
		var lines := Pictures.hint(t)
		var longest: int = lines.map(func(l): return l.size()).max()
		var dots := 100.0 if longest <= 4 else (68.0 if longest <= 9 else 58.0)
		var hint: VBoxContainer = ui.well(null, 14.0)
		for line in lines:
			_hint_row(ui, line, dots, hint)
	_answers(ui, core, t)
	if t["input_mode"] != "choice3":
		_type_answer(ui, core, t)


## What the task is about: things to count in one or two groups, the shape to find or the clock.
static func _things(ui, t: Dictionary, solved: bool) -> void:
	match t["kind"]:
		"clock":      # FR-010: a clock with hands, which also carries the hint
			if t["hint"]:
				ui.sub("gate.hint_picture")
			_clock_face(ui, ui.picture(Pictures.clock(t["answer"]["h"], t["answer"]["m"], t["hint"] or solved), ui.flow(), Vector2.ONE * CLOCK))
		"shape":      # the shape to find, so the task can be solved without reading (FR-010 AC-3)
			ui.picture(load(ui.ICON % ("shapes/" + t["answer"])), ui.flow(ui.well()), Vector2.ONE * 128.0)
	var groups: Array = t["item_groups"]
	if groups.is_empty():
		return
	var most: int = groups.max()
	var size := 84.0 if most <= 5 and groups.size() == 1 else (64.0 if most <= 10 else 52.0)
	var row: HBoxContainer = ui.line()
	for i in groups.size():
		if i > 0 and t["kind"] == "arith":
			ui.plain("+" if t["op"] == "+" else "−", row).add_theme_font_size_override("font_size", 52)
		var well: VBoxContainer = ui.well(row)
		var items: HFlowContainer = ui.flow(well, 10, int(groups[i]), Vector2.ONE * size, (ui.inner_width() - 60.0 * (groups.size() - 1)) / groups.size() - 36.0)
		for n in int(groups[i]):
			ui.picture(load(ui.ICON % ("items/" + str(t["item"]))), items, Vector2.ONE * size)
		if int(groups[i]) == 0:      # nothing to count, shown as on the answers
			ui.picture(load(Pictures.NUMBER % 0), items, Vector2.ONE * size)


static func _answers(ui, core, t: Dictionary) -> void:
	var r: HBoxContainer = ui.line()
	for i in t["choices"].size():
		var idx: int = i
		var names := answer_names(t["choices"][i])
		var act := func(): _show_answer(ui, core.answer_choice(idx))
		var b: Button
		if i < t["choice_pictures"].size():
			b = ui.picture_button(load(t["choice_pictures"][i]), names[0] if names.size() == 1 else names, act, r, ANSWER)
		else:
			b = ui.button("", act, "Card", r)
			b.text = _answer_text(t["choices"][i])
			b.custom_minimum_size.y = 96.0
			b.add_theme_font_size_override("font_size", 40)
			ui.voice(b, names)
		b.set_meta("fid", "answer|%d" % i)


## Ages 7 and up may type the answer too.
static func _type_answer(ui, core, t: Dictionary) -> void:
	var r: HBoxContainer = ui.line()
	var how: Label = ui._grow(ui.plain(core.text("gate.type_hint"), r))
	how.theme_type_variation = "Sub"
	how.add_theme_font_size_override("font_size", 26)
	var typed: LineEdit = ui.text_field("gate.type_hint", r)
	typed.custom_minimum_size.x = 300
	typed.alignment = HORIZONTAL_ALIGNMENT_CENTER
	if t["kind"] == "clock":      # how a time is written, never the answer itself
		typed.placeholder_text = "3:45" if t["answer"] != {"h": 3, "m": 45} else "10:30"
	typed.text_submitted.connect(func(s): _show_answer(ui, core.answer_typed(s), typed))


## FR-012 AC-2: the way to the answer, one step on a line.
static func _solution(ui, core, t: Dictionary) -> void:
	var well: VBoxContainer = ui.well()
	for keys in Mathprog.solution_lines(t):
		var counting: bool = keys.all(func(k): return k.begins_with("num."))
		var text := ", ".join(keys.map(func(k): return k.substr(4))) if counting else _line(core, keys)
		if t["kind"] == "clock":
			text = "%s = %s" % [text, _answer_text(t["answer"])]
		ui._grow(ui.plain(text, well))


## The hours on the clock face; the picture itself has only lines, because fonts belong to the menus.
static func _clock_face(ui, face: TextureRect) -> void:
	for h in range(1, 13):
		var l: Label = ui.plain(str(h), face)
		l.add_theme_font_size_override("font_size", 24)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(40, 34)
		l.position = Vector2.ONE * CLOCK / 2.0 + Vector2.UP.rotated(deg_to_rad(h * 30.0)) * CLOCK * Pictures.HOURS_AT - l.size / 2.0


## dots: the size of a picture with dots. Each stands on a small card of its own, so that groups are seen as groups.
static func _hint_row(ui, line: Array, dots: float, parent: Node) -> void:
	var cards: int = line.filter(func(p): return p["picture"] != null and not p["picture"] is ImageTexture).size()
	var r: HFlowContainer = ui.flow(parent, 6, cards, Vector2.ONE * (dots + 16.0) if cards > 0 else Vector2.ZERO, ui.inner_width() - 28.0)
	for part in line:
		var both := VBoxContainer.new()
		both.alignment = BoxContainer.ALIGNMENT_BEGIN if part["picture"] is ImageTexture else BoxContainer.ALIGNMENT_CENTER
		both.add_theme_constant_override("separation", 0)
		r.add_child(both)
		if part["picture"] is ImageTexture:
			ui.picture(part["picture"], both, part["picture"].get_size())
		elif part["picture"] != null:
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", Style.frame(Style.box(Color.WHITE, 16, 6.0), 2, Style.LINE))
			both.add_child(card)
			ui.picture(part["picture"], card, Vector2.ONE * dots)
		if part["text"] != "":
			var l: Label = ui.plain(ui.in_letters(part["text"]), both)
			l.add_theme_font_size_override("font_size", 24 if part["picture"] != null else 48)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## The question as it is written: every sentence begins with a task.* key and ends with its mark (UX-41). A calculation ends with
## "= ?", which is read as "Kui palju see on?".
static func sentences(core, keys: Array) -> String:
	var parts := []
	for k: String in keys:
		if parts.is_empty() or k.begins_with("task."):
			parts.append([])
		parts[-1].append(k)
	var out := []
	for part: Array in parts:
		if part == ["task.how_much"]:
			out.append("?")
			continue
		var text := _line(core, part)
		var asks: bool = ASKING.any(func(a): return part[0].begins_with(a))
		out.append(text if text[-1] in [".", "?", "!", "="] else text + ("?" if asks else "."))
	return " ".join(out)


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
