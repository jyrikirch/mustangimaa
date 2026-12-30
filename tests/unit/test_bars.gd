extends RefCounted

const Bars = preload("res://src/core/bars.gd")


func _full() -> Dictionary:
	return {"food": 80.0, "water": 80.0, "clean": 80.0, "energy": 80.0, "mood": 80.0}


func test_bars_never_leave_0_to_100(t) -> void:
	var b := _full()
	for i in 100:
		Bars.apply_food(b)
		Bars.apply_water(b)
		Bars.apply_care(b, "brush")
	for k in b:
		t.check(b[k] <= 100.0, "%s stays at most 100" % k)
	for i in 100000:
		Bars.step(b, "ride", "canter", 1.0)
	for k in b:
		t.check(b[k] >= 0.0, "%s stays at least 0" % k)


func test_stall_rests_and_riding_tires(t) -> void:
	var b := _full()
	Bars.step(b, "stall", "halt", 60.0)
	t.check(b["energy"] > 80.0, "the stall restores energy")
	var r := _full()
	Bars.step(r, "ride", "canter", 60.0)
	t.check(r["energy"] < 80.0, "riding uses energy")
	t.check(r["food"] < b["food"], "riding makes the horse hungrier")


func test_low_bar_lowers_mood(t) -> void:
	var b := _full()
	b["water"] = 10.0
	var before: float = b["mood"]
	Bars.step(b, "stall", "halt", 10.0)
	t.check(b["mood"] < before, "a low bar makes the horse sad")


func test_care_and_food_amounts(t) -> void:
	var b := {"food": 30.0, "water": 30.0, "clean": 40.0, "energy": 50.0, "mood": 50.0}
	Bars.apply_care(b, "brush")
	t.check(b["clean"] >= 60.0, "brushing raises cleanliness by at least 20")
	Bars.apply_food(b)
	t.check(b["food"] >= 60.0, "hay raises food by at least 30")
	Bars.apply_water(b)
	t.check(b["water"] >= 70.0, "water raises thirst by at least 40")
	var mood: float = b["mood"]
	Bars.apply_treat(b)
	t.check(b["mood"] > mood, "a treat raises mood")
