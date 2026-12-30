extends RefCounted
## FR-033: where the 3D view shows the horse for the logic's position (src/game/ride_view.gd), without any scene.

const Riding = preload("res://src/core/riding.gd")
const RideView = preload("res://src/game/ride_view.gd")
const Map = preload("res://src/game/farm_map.gd")
const DT := 1.0 / 60.0


## Rides Ponirada in canter over the first obstacle; press: metres before it where jump is pressed (0 = never).
func _ride(press: float, size := 1.0) -> Dictionary:
	var r := Riding.new("7-9")
	r.start("pony")
	r.gait = "canter"
	var v := RideView.new()
	var d := 12.0
	var out := {"nearest": 99.0, "still": 0, "phases": [], "knocked": -1, "back": 0.0, "end": 0.0}
	var last := 0.0
	var pressed := false
	for i in 400:
		if press > 0.0 and r.pos >= d - press and not pressed:
			pressed = true
			for e in r.input("jump", true):
				v.press(e["clean"], e["obstacle"])
		r.step(DT)
		v.step("pony", r.state(), size, false, false, DT)
		var shown := v.place.x - Map.TRACK_START["pony"][0].x
		if r.cleared == 0:
			out["nearest"] = minf(out["nearest"], d - shown)
		if r.faults > 0 and v.speed == 0.0:
			out["still"] += 1
		if i > 0 and not v.cut:
			out["back"] = maxf(out["back"], last - shown)
		last = shown
		if v.jump_phase >= 0.0:
			out["phases"].append(v.jump_phase)
		if v.knocked >= 0:
			out["knocked"] = v.knocked
		out["end"] = shown - r.pos
		if r.pos > d + 4.0:
			break
	return out


func test_a_refusing_horse_stands_well_before_the_obstacle(t) -> void:
	var o := _ride(0.0)
	t.check(o["still"] > 30, "it stands still for a while (%d frames)" % o["still"])
	t.check(o["nearest"] >= RideView.HOLD_AT - 0.01, "never closer than %.2f m (%.2f)" % [RideView.HOLD_AT, o["nearest"]])


func test_a_jump_runs_through_the_whole_clip_forwards(t) -> void:
	for press in [6.0, 4.0, 2.0]:
		var o := _ride(press)
		var p: Array = o["phases"]
		t.check(p.size() >= 18,"pressed %.0f m before: the jump is shown (%d frames)" % [press, p.size()])
		for i in p.size() - 1:
			if p[i + 1] < p[i]:
				t.check(false, "pressed %.0f m before: the clip runs backwards" % press)
				break
		t.check(o["back"] < 0.001, "the horse never moves backwards")
		t.check(o["knocked"] == -1, "a clean jump leaves the rail")
		t.check(absf(o["end"]) < 0.05, "after landing the view is where the logic is (%.2f m off)" % o["end"])


func test_a_badly_timed_jump_hits_the_right_rail(t) -> void:
	t.check(_ride(7.0)["knocked"] == 0, "too early: the first rail falls")
	t.check(_ride(0.9)["knocked"] == 0, "too late: the first rail falls")


func test_a_press_in_the_air_belongs_to_the_next_obstacle(t) -> void:
	var v := RideView.new()
	var hit := []
	var st := {"on_course": true, "progress": 0.0, "obstacles_cleared": 0, "heading": 0.0, "track_heading": 0.0, "gait": "canter"}
	v.press(true, 0)
	for i in 400:
		var pos := 8.0 + i * 0.05
		st["progress"] = pos / 58.0
		st["obstacles_cleared"] = 0 if pos < 12.0 else (1 if pos < 24.0 else 2)
		if i == 85:      # 0.25 m behind the first obstacle, still in the air
			v.press(false, 1)
		v.step("pony", st, 1.0, false, false, DT)
		if i == 90:
			t.check(v.jump_phase > 0.5, "the first jump goes on to its landing")
		if v.knocked >= 0:
			hit.append(v.knocked)
	t.check(hit == [1], "only the second rail falls (%s)" % [hit])


func test_a_late_press_on_a_slow_pc_knocks_the_rail_it_was_meant_for(t) -> void:
	# CODE-20: one long frame took the logic past the first obstacle before the view saw the press.
	var v := RideView.new()
	var st := {"on_course": true, "progress": 11.6 / 58.0, "obstacles_cleared": 0, "heading": 0.0, "track_heading": 0.0, "gait": "canter"}
	v.step("pony", st, 1.0, false, false, DT)
	v.press(false, 0)
	var hit := []
	for i in 60:
		st["progress"] = (12.2 + i * 0.1) / 58.0
		st["obstacles_cleared"] = 1
		v.step("pony", st, 1.0, false, false, DT)
		if v.knocked >= 0:
			hit.append(v.knocked)
	t.check(hit == [0], "the first rail falls, not the second (%s)" % [hit])


func test_the_rider_folds_for_the_jump_and_sits_up_again(t) -> void:
	for press in [6.0, 4.0, 1.0]:
		var r := Riding.new("7-9")
		r.start("pony")
		r.gait = "canter"
		var v := RideView.new()
		var at_rail := 0.0
		var last := 0.0
		var jerk := 0.0
		for i in 300:
			if r.pos >= 12.0 - press:
				for e in r.input("jump", true):
					v.press(e["clean"], e["obstacle"])
			r.step(DT)
			if r.pos > 18.0:
				break
			v.step("pony", r.state(), 1.0, false, false, DT)
			if absf(v.place.x - Map.TRACK_START["pony"][0].x - 12.0) < 0.3:
				at_rail = maxf(at_rail, v.fold)
			jerk = maxf(jerk, absf(v.fold - last))
			last = v.fold
		t.check(at_rail > 0.7, "pressed %.0f m before: folded over the rail (%.2f)" % [press, at_rail])
		t.check(jerk <= RideView.FOLD_RATE * DT + 0.001, "smoothly (%.2f in one frame)" % jerk)
		t.check(last < 0.01, "sitting again before the next obstacle (%.2f)" % last)


func test_the_pony_jumps_higher_over_high_rails(t) -> void:
	var v := RideView.new()
	v.press(true, 4)
	var highest := 0.0
	for i in 200:
		v.step("meadow", {"on_course": true, "progress": (81.0 + i * 0.05) / 112.0, "obstacles_cleared": 4, "heading": 90.0,
			"track_heading": 90.0, "gait": "trot"}, 0.75, true, false, DT)
		highest = maxf(highest, v.lift)
	t.check(highest > 0.1, "extra height %.2f m" % highest)


func test_turning_right_turns_the_horse_to_the_right(t) -> void:
	var v := RideView.new()
	var st := {"on_course": true, "progress": 0.1, "obstacles_cleared": 0, "heading": 0.0, "track_heading": 0.0, "gait": "walk"}
	v.step("pony", st, 1.0, false, false, DT)
	var before := Map.direction(v.yaw)
	st["heading"] = 10.0
	v.step("pony", st, 1.0, false, false, DT)
	# Riding east, right is south (+y on the map).
	t.check(before.cross(Map.direction(v.yaw)) > 0.0, "the horse turns to its right")
	t.check(v.turning > 0.5, "and so do the hands")
