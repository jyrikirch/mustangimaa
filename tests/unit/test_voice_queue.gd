extends RefCounted
## What is said one after the other (FR-015 AC-1, FR-016 AC-1, FR-018, FR-019): the speaker button reads all its texts,
## the end of a ride praises, tells the news and reads the result, and an old result does not follow to the next ride.

const H = preload("res://tests/unit/scene_helpers.gd")


func _heard(c, seconds: float) -> Array:
	var out := []
	for i in int(seconds / 0.1):
		for k in c.speaking():
			if out.is_empty() or out[-1] != k:
				out.append(k)
		c.advance(0.1)
	return out


func test_the_speaker_button_reads_all_its_texts_in_order(t) -> void:
	var c = H.core_with_profile("queue")
	c.speak_all(["num.3", "no.such.key", "op.plus", "num.2"])
	t.check(_heard(c, 8.0) == ["num.3", "op.plus", "num.2"], "every known text is read, one after the other")
	t.check(c.drain_events().is_empty(), "the texts are on the screen already, so no message is shown for them")


func test_the_end_of_a_ride_is_told_in_full(t) -> void:
	var c = H.core_with_profile("told")
	c.pause()
	c.open_parent_gate()
	var task: Dictionary = c.open_parent_gate()
	c.answer_parent_gate(str(task["a"] * task["b"]))
	c.set_setting("read_aloud", true)
	c.close_settings()
	c.pause_select("continue")
	t.check(H.mounted_in_arena(c) and c.start_course("pony") and H.finish_ride(c), "a ride to the end")
	var said := _heard(c, 30.0)
	var praise := said.filter(func(k): return k.begins_with("praise."))
	t.check(praise.size() == 1, "praised once (%s)" % [said])
	var order := [said.find("course.meadow_unlocked"), said.find("ride.time"), said.find("ride.faults"), said.find("num.0")]
	t.check(order.min() > 0 and order[0] < order[1] and order[1] < order[2] and order[2] < order[3],
		"after the praise the news, the time and the faults (%s)" % [said])
	t.check(said.has("result.star.time") and said.has("result.star.clean"), "the stars that were won are named (%s)" % [said])


func test_a_name_waits_for_a_first_explanation(t) -> void:
	# The explanation is heard once in the whole game, so a button under the mouse must not cut it off.
	var c = H.core_with_profile("wait")
	c.begin_care("brush")
	c.speak_name("care.comb")
	c.speak_name("care.brush")
	t.check(c.speaking() == ["explain.care"], "the explanation goes on (%s)" % [c.speaking()])
	c.skip_explanation()
	t.check(c.speaking() == ["care.brush"], "then only the last name is read (%s)" % [c.speaking()])


func test_an_old_result_ends_when_the_rider_mounts_again(t) -> void:
	var c = H.core_with_profile("old")
	t.check(H.mounted_in_arena(c) and c.start_course("pony") and H.finish_ride(c), "a ride to the end")
	t.check(not c.last_ride_result().is_empty(), "it has a result")
	c.dismount()
	t.check(bool(c.mount()["ok"]), "mounted again")
	t.check(c.last_ride_result().is_empty(), "the result of the ride before is gone")


func test_a_jump_tells_its_obstacle(t) -> void:
	var c = H.core_with_profile("which")
	t.check(H.mounted_in_arena(c) and c.start_course("pony"), "on the course")
	c.drain_events()
	for i in 400:
		if float(c.ride_state()["takeoff_in"]) <= 0.0:
			break
		c.advance(0.05)
	c.ride_input("jump")
	var jump: Array = c.drain_events().filter(func(e): return e["type"] == "jump")
	t.check(jump.size() == 1 and jump[0].get("obstacle", -1) == 0, "the first obstacle (%s)" % [jump])
