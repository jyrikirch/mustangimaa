extends RefCounted
## FR-004 AC-4 to AC-8: how the view swings behind the walking character, in numbers. With real keys and the real camera this is
## tested in tests/acceptance/game/suites/test_fr004_view.gd.

const ViewTurn = preload("res://src/game/view_turn.gd")
const DT := 1.0 / 60.0


## Turns by `by` degrees; returns {within: seconds until 10 degrees are left, past: degrees too far, fastest, jolt, side}.
func _turn(by: float, dt := DT, rate := 0.0) -> Dictionary:
	var v := ViewTurn.new()
	v._rate = rate
	var to := v.yaw + by
	var out := {"within": INF, "past": 0.0, "fastest": 0.0, "jolt": 0.0, "side": 0.0}
	var gone := 0.0
	var before := rate
	for i in roundi(4.0 / dt):
		var yaw := v.yaw
		v.turn(to, dt)
		var step := wrapf(v.yaw - yaw, -180.0, 180.0)
		gone += step
		if out["side"] == 0.0 and absf(gone) > 20.0:
			out["side"] = signf(gone)
		out["fastest"] = maxf(out["fastest"], absf(step / dt))
		out["jolt"] = maxf(out["jolt"], absf(step / dt - before) / dt)
		before = step / dt
		var left := absf(wrapf(to - v.yaw, -180.0, 180.0))
		if left <= 10.0:
			out["within"] = minf(out["within"], (i + 1) * dt)
		out["past"] = maxf(out["past"], absf(gone) - absf(by) if absf(by) < 179.0 else absf(gone) - 180.0)
	out["left"] = absf(wrapf(to - v.yaw, -180.0, 180.0))
	return out


func test_a_turn_is_gentle_and_in_time(t) -> void:
	for dt in [DT, 1.0 / 30.0, 1.0 / 144.0, 0.2]:
		for by in [45.0, -90.0, 90.0, 135.0, -150.0, 180.0]:
			var r := _turn(by, dt)
			var who := "%.0f degrees in steps of %.3f s: %s" % [by, dt, r]
			t.check(r["within"] <= (1.5 if absf(by) <= 90.0 else 2.5), who)
			t.check(r["fastest"] <= 90.5 and r["jolt"] <= 501.0, who)
			t.check(r["past"] < 0.5 and r["left"] < 0.1, who)


func test_turning_round_always_goes_over_the_right(t) -> void:
	for by in [180.0, -180.0, 179.99, -179.99, 180.01, 179.2]:
		for rate in [0.0, 90.0, -90.0]:      # also when it still swings to the left or the right
			var r := _turn(by, DT, rate)
			t.check(r["within"] <= 2.5 and r["left"] < 0.1, "%.2f degrees at %.0f: %s" % [by, rate, r])
			if rate == 0.0:
				t.check(r["side"] == -1.0, "%.2f degrees goes to the right" % by)


func test_it_comes_to_rest_and_goes_on(t) -> void:
	var v := ViewTurn.new()
	for i in 30:
		v.turn(0.0, DT)
	t.check(v._rate < -85.0, "it turns to the right (%.0f)" % v._rate)
	for i in 28:
		v.rest(DT)
	var still := v.yaw
	v.rest(1.0)
	t.check(v.yaw == still and still > 5.0, "at rest within half a second, on the way (%.1f)" % still)
	v.rest(0.0)
	v.turn(0.0, 0.0)
	t.check(v.yaw == still, "no time, no turn")
	for i in 200:
		v.turn(0.0, DT)
	t.check(absf(v.yaw) < 0.1, "with the next step it goes on (%.1f)" % v.yaw)
	v.cut(-120.0)
	v.rest(1.0)
	t.check(v.yaw == -120.0, "a cut is there at once and rests")
