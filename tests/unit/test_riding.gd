extends RefCounted

const Riding = preload("res://src/core/riding.gd")
const Catalog = preload("res://src/core/catalog.gd")


func _ride_to(r, distance: float) -> void:
	while r.pos < distance and r.on_course:
		r.step(0.01)


func test_clean_jump_at_takeoff_point(t) -> void:
	var r = Riding.new("7-9")
	r.start("pony")
	r.gait = "trot"
	_ride_to(r, float(Catalog.COURSES["pony"]["obstacles"][0]) - Riding.TAKEOFF_BEFORE)
	var ev: Array = r.input("jump", true)
	t.check(ev.size() == 1 and ev[0]["clean"], "a press at the take-off point is clean")
	t.check(r.faults == 0, "no fault")


func test_far_too_early_press_is_ignored(t) -> void:
	var r = Riding.new("7-9")
	r.start("pony")
	r.gait = "trot"
	t.check(r.input("jump", true).is_empty(), "a press far from the obstacle does nothing")


func test_no_press_is_a_refusal_with_run_up(t) -> void:
	var r = Riding.new("7-9")
	r.start("pony")
	r.gait = "trot"
	var first := float(Catalog.COURSES["pony"]["obstacles"][0])
	var refused := false
	while r.pos < first and not refused:
		for e in r.step(0.01):
			refused = refused or e["type"] == "_refusal"
	t.check(refused, "the horse refuses when nothing is pressed")
	t.check(r.faults == 1, "a refusal is one fault")
	for i in int(Riding.STOP_TIME / 0.01) + 5:
		r.step(0.01)
	t.check(r.pos <= first - Riding.RUN_UP + 0.5, "the horse goes back for a new run-up")
	t.check(r.cleared == 0, "the obstacle is still ahead")


func test_small_children_trot_by_themselves(t) -> void:
	var r = Riding.new("3-4")
	r.start("pony")
	t.check(r.gait == "trot", "ages 3-6 trot automatically")
	r.input("up", true)
	t.check(r.gait == "trot", "the pace stays steady")


func test_finish_after_all_obstacles(t) -> void:
	var r = Riding.new("7-9")
	r.start("pony")
	r.gait = "canter"
	var finished := false
	var guard := 0
	while not finished and guard < 100000:
		guard += 1
		if r.takeoff_in() <= 0.0:
			r.input("jump", true)
		for e in r.step(0.01):
			finished = finished or e["type"] == "_finish"
	t.check(finished, "the course ends at the finish")
	t.check(r.cleared == Catalog.COURSES["pony"]["obstacles"].size(), "all obstacles were jumped")
