extends RefCounted
## The pictures of the gate tasks: every task that gets a hint has one that says the same as the task (FR-011 AC-3), and
## a clock task shows the clock (FR-010). Also the long names on the stall boards (UX-32).

const H = preload("res://tests/unit/scene_helpers.gd")
const MathTasks = preload("res://src/core/math_tasks.gd")
const Pictures = preload("res://src/game/ui_task_pictures.gd")
const Ui = preload("res://src/game/ui.gd")
const World = preload("res://src/game/world.gd")
const Buildings = preload("res://src/game/buildings.gd")


## The number of dots on the pictures of a hint row.
func _dots(row: Array) -> int:
	var sum := 0
	for part in row:
		if part["picture"] != null:
			sum += int(part["picture"].resource_path.get_file())
	return sum


func test_every_hint_has_a_picture_and_shows_the_numbers_of_the_task(t) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for age in MathTasks.STAGES:
		for stage in range(1, MathTasks.stage_count(age) + 1):
			for i in 60:
				var task := MathTasks.generate(age, stage, rng)
				var rows := Pictures.hint(task)
				if task["kind"] in ["shape", "clock"]:
					t.check(rows.is_empty(), "%s %d is a picture itself" % [age, stage])
					continue
				var many: int = rows.reduce(func(n, r): return n + r.filter(func(p): return p["picture"] != null).size(), 0)
				if many == 0 or rows.any(func(r): return r.size() > 40):
					t.check(false, "%s %d %s: %d pictures" % [age, stage, task["operands"], many])
					break
				if task["kind"] != "arith" or age in ["3-4", "5-6"]:
					continue
				var o: Array = task["operands"]
				var shown := rows.map(_dots)
				var want: Array = {"*": [o[0] * o[1]], "/": [o[0]]}.get(task["op"], o)
				if shown != want:
					t.check(false, "%s %d: %s %s %s is shown as %s dots" % [age, stage, o[0], task["op"], o[1], shown])
					break


func test_a_percent_hint_cuts_the_whole_into_equal_parts(t) -> void:
	for p in {5: 20, 10: 10, 15: 20, 20: 5, 25: 4, 30: 10, 40: 5, 50: 2, 75: 4}:
		var n: int = {5: 20, 10: 10, 15: 20, 20: 5, 25: 4, 30: 10, 40: 5, 50: 2, 75: 4}[p]
		var rows := Pictures.hint({"kind": "percent", "op": "percent_of", "operands": [p, 80], "input_mode": "type_or_choice4", "answer": 0})
		t.check(rows[1].size() == n, "%d %% of %d parts (%d)" % [p, n, rows[1].size()])


func test_a_clock_task_shows_a_clock(t) -> void:
	var c = H.core_with_profile("clock", "7-9")
	c._cur["math"]["stage"] = 6
	c.lead_horse_to("paddock")
	H.wait_until(c, func(): return c.location() == "paddock")
	c.lead_horse_to("arena")
	t.check(c.current_task()["kind"] == "clock", "a clock task")
	var ui: CanvasLayer = Ui.new()
	t.root.add_child(ui)
	ui.setup(c)
	ui.refresh(0.016)
	var faces := ui.find_children("*", "TextureRect", true, false).filter(func(r): return r.custom_minimum_size.x > 200.0)
	t.check(faces.size() == 1, "one clock face is on the gate")
	ui.get_parent().remove_child(ui)
	ui.free()


func test_a_long_horse_name_fits_its_board(t) -> void:
	var c = H.core_with_profile("board")
	for h in c.horses():
		c.name_horse(h["id"], "Wwwwwwwwwwwwwwwwwwww")
	var w: Node3D = World.new()
	t.root.add_child(w)
	w.show_state(c, 0.016)
	for l: Label3D in w.find_children("*", "Label3D", true, false):
		var wide: float = l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x * l.pixel_size
		t.check(l.text != "" and wide <= Buildings.SIGN_WIDTH + 0.01, "\"%s\" is %.2f m wide" % [l.text, wide])
	w.get_parent().remove_child(w)
	w.free()
