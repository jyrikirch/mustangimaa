extends RefCounted

const P = preload("res://src/core/math_progress.gd")


func test_moves_up_after_nine_of_ten(t) -> void:
	var m := P.fresh()
	for i in 10:
		P.record(m, i != 0)
	P.maybe_promote(m, 5)
	t.check(m["stage"] == 2, "9 of 10 right moves to stage 2")
	t.check(m["recent"].is_empty() and m["stage_solved"] == 0, "the new stage starts with a clean record")
	t.check(m["solved"] == 10, "the overall count stays")


func test_stays_with_eight_of_ten(t) -> void:
	var m := P.fresh()
	for i in 10:
		P.record(m, i >= 2)
	P.maybe_promote(m, 5)
	t.check(m["stage"] == 1, "8 of 10 is not enough without the 2 hours")


func test_moves_up_after_two_hours_with_half_right(t) -> void:
	var m := P.fresh()
	m["stage_play_time"] = P.STAGE_SECONDS
	for i in 4:
		P.record(m, i < 2)
	P.maybe_promote(m, 5)
	t.check(m["stage"] == 2, "2 hours and 50 % right moves up")


func test_last_stage_mixes_instead_of_moving(t) -> void:
	var m := P.fresh()
	m["stage"] = 5
	for i in 10:
		P.record(m, true)
	P.maybe_promote(m, 5)
	t.check(m["stage"] == 5 and m["mixed"], "the last stage stays and tasks mix")


func test_hint_after_two_hours_under_half(t) -> void:
	var m := P.fresh()
	m["stage_play_time"] = P.STAGE_SECONDS + 1.0
	for i in 4:
		P.record(m, i == 0)
	t.check(P.hint_needed(m), "under half right after 2 hours needs a hint")
	m["stage_play_time"] = 10.0
	t.check(not P.hint_needed(m), "no hint before 2 hours")


func test_record_keeps_last_ten_and_twenty(t) -> void:
	var m := P.fresh()
	for i in 25:
		P.record(m, true)
	t.check(m["recent"].size() == 10, "recent holds 10")
	t.check(m["history"].size() == 20, "history holds 20")


func test_restart_keeps_overall_count(t) -> void:
	var m := P.fresh()
	m["stage"] = 4
	P.record(m, true)
	P.restart(m)
	t.check(m["stage"] == 1 and m["solved"] == 1, "a new age group starts at stage 1 and keeps the total")


func test_parse_typed(t) -> void:
	t.check(P.parse_typed(" 42 ", {"kind": "arith"}) == 42, "an integer")
	t.check(P.parse_typed("2,5", {"kind": "arith"}) == 2.5, "a decimal comma")
	t.check(P.parse_typed("3.0", {"kind": "arith"}) == 3, "a whole decimal becomes an integer")
	t.check(P.parse_typed("kaks", {"kind": "arith"}) == null, "words are not an answer")
	t.check(P.parse_typed("7:45", {"kind": "clock"}) == {"h": 7, "m": 45}, "a clock time")
	t.check(P.parse_typed("745", {"kind": "clock"}) == {"h": 7, "m": 45}, "also without the colon (UX-36)")


func test_percent(t) -> void:
	t.check(P.percent([true, false, true]) == 66.7, "two of three is 66.7 %")
	t.check(P.percent([]) == 0.0, "no results is 0 %")
