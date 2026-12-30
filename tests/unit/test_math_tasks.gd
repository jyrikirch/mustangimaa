extends RefCounted

const MathTasks = preload("res://src/core/math_tasks.gd")
const Catalog = preload("res://src/core/catalog.gd")
const Texts = preload("res://src/core/texts.gd")


func test_every_stage_generates_a_task_with_an_answer(t) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for age in Catalog.AGE_GROUPS:
		for stage in range(1, MathTasks.stage_count(age) + 1):
			for i in 30:
				var task := MathTasks.generate(age, stage, rng)
				t.check(task.has("answer") and task.has("kind"), "%s stage %d has an answer" % [age, stage])
				if task.has("choices"):
					t.check(task["choices"].has(task["answer"]), "%s stage %d choices hold the answer" % [age, stage])


func test_small_children_choices_stay_within_20(t) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 200:
		for c in MathTasks.number_choices(rng.randi_range(0, 20), 3, rng, 20):
			t.check(c >= 0 and c <= 20, "choice %d within 0..20" % c)


func test_number_speech_uses_existing_keys(t) -> void:
	for n in [0, 7, 21, 115, 999, 1000, 1234, 25000]:
		for key in MathTasks.number_speech(n):
			t.check(Texts.has_key(key), "%d: key %s exists" % [n, key])


func test_clock_speech_quarters(t) -> void:
	t.check(MathTasks.clock_speech(7, 0).size() > 0, "a full hour")
	for m in [15, 30, 45]:
		for key in MathTasks.clock_speech(7, m):
			t.check(Texts.has_key(key), "%d minutes: key %s exists" % [m, key])
