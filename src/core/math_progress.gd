extends RefCounted
## FR-011 adaptive difficulty and FR-012 solutions. Works on the profile's "math" Dictionary.

const MathTasks = preload("res://src/core/math_tasks.gd")

const STAGE_SECONDS := 7200.0     # 2 hours of game time on a stage
const RECENT := 10
const HISTORY := 20


static func fresh() -> Dictionary:
	return {"stage": 1, "stage_play_time": 0.0, "recent": [], "history": [], "stage_solved": 0, "solved": 0,
		"mixed": false}


## FR-026 AC-1: a new age group starts from stage 1; the overall counts stay.
static func restart(m: Dictionary) -> void:
	m.merge({"stage": 1, "stage_play_time": 0.0, "recent": [], "stage_solved": 0, "mixed": false}, true)


static func share(results: Array) -> float:
	if results.is_empty():
		return 0.0
	return float(results.filter(func(x): return x).size()) / float(results.size())


static func percent(results: Array) -> float:
	return roundf(share(results) * 1000.0) / 10.0


## FR-011 AC-1, AC-2, AC-4: move up when the time and success rule or the 9-of-10 rule holds;
## on the last stage the stage stays and tasks start to mix (AC-4). Never moves down (AC-5).
static func maybe_promote(m: Dictionary, last_stage: int) -> void:
	var recent: Array = m["recent"]
	var by_time: bool = m["stage_play_time"] >= STAGE_SECONDS and not recent.is_empty() and share(recent) >= 0.5
	var by_skill: bool = m["stage_solved"] >= RECENT and recent.filter(func(x): return x).size() >= 9
	if not (by_time or by_skill):
		return
	if m["stage"] < last_stage:
		m.merge({"stage": m["stage"] + 1, "stage_play_time": 0.0, "recent": [], "stage_solved": 0}, true)
	else:
		m["mixed"] = true


## FR-011 AC-3: a picture hint while under half of the last 10 are right after 2 hours on the stage.
static func hint_needed(m: Dictionary) -> bool:
	return m["stage_play_time"] >= STAGE_SECONDS and not m["recent"].is_empty() and share(m["recent"]) < 0.5


## A task counts as right when its first answer was right.
static func record(m: Dictionary, first_right: bool) -> void:
	m["recent"].append(first_right)
	m["history"].append(first_right)
	m["recent"] = m["recent"].slice(-RECENT)
	m["history"] = m["history"].slice(-HISTORY)
	m["stage_solved"] += 1
	m["solved"] += 1


## FR-012 AC-2: the worked solution as speech keys, in the order they are read.
static func solution_steps(t: Dictionary) -> Array:
	var out := []
	for line in solution_lines(t):
		out.append_array(line)
	return out


## The worked solution step by step: one Array of speech keys for each line. Small children count the things in the picture;
## the others get the calculation and then the answer with its unit.
static func solution_lines(t: Dictionary) -> Array:
	var o: Array = t["operands"]
	var out := []
	var unit := []
	match str(t["kind"]):
		"count", "compare":
			out = o.map(func(n): return range(1, int(n) + 1).map(func(i): return "num.%d" % i))
		"arith":
			return [_sum([o[0], t["op"], o[1]], t["answer"])]
		"money":
			var euros := int(o[0]) / 100
			out = [_say(euros) + ["word.euro" if euros == 1 else "word.euros", "word.is"] + _say(o[0]) + ["word.cents"],
				_sum([o[0], "-", o[1]], t["answer"])]
		"fraction":
			out = [_sum([o[1], "/", o[0]], t["answer"])]
		"percent":
			var part := int(o[1]) * int(o[0]) / 100
			out = [_sum([o[1], "*", o[0], "/", 100], part)]
			if t["op"] != "percent_of":
				out.append(_sum([o[1], "-" if t["op"] == "discount" else "+", part], t["answer"]))
				unit = ["word.euros"]
		"units":
			var to_big: bool = int(o[0]) > int(t["answer"])
			out = [_sum([o[0], "/", int(o[0]) / int(t["answer"])] if to_big else [o[0], "*", int(t["answer"]) / int(o[0])], t["answer"])]
			unit = ["unit.%s" % o[2]]
		"profit":
			out = [_sum([o[0], "-", o[1], "-", o[2]], t["answer"])]
			unit = ["word.euros"]
		"budget":      # as many times the price as fits, and what is left over
			var spent := int(t["answer"]) * int(o[1])
			out = [_sum([t["answer"], "*", o[1]], spent), _sum([o[0], "-", spent], int(o[0]) - spent)]
		"equation":
			out = [["word.x", "word.equals"] + _sum([o[1], "-" if t["op"] == "x+a=b" else "/", o[0]], t["answer"])]
	return out + [["gate.solution_is"] + MathTasks.answer_speech(t) + unit]


const OP_KEY := {"+": "op.plus", "-": "op.minus", "*": "op.times", "/": "op.divided"}


## A calculation as speech keys: numbers and signs in turn, then "võrdub" and the result.
static func _sum(parts: Array, result) -> Array:
	var out := []
	for p in parts:
		if p is String:
			out.append(OP_KEY[p])
		else:
			out.append_array(_say(p))
	return out + ["word.equals"] + _say(result)


static func _say(n) -> Array:
	return MathTasks.number_speech(int(n))


## Typed answer -> value comparable with the task answer, or null when it is not an answer at all.
static func parse_typed(text: String, t: Dictionary):
	var s := text.strip_edges().replace(",", ".")
	if t.get("kind") == "clock":
		# "345" is 3:45 too: the child has read the clock and written digits (UX-36).
		var re := RegEx.create_from_string("^(\\d{1,2})[:. ]?(\\d{2})$")
		var m := re.search(s)
		return null if m == null else {"h": int(m.get_string(1)), "m": int(m.get_string(2))}
	if t.get("kind") == "shape" or s.length() > 12:
		return null
	if s.is_valid_int():
		return int(s)
	if s.is_valid_float():
		var f := float(s)
		return int(f) if f == floorf(f) else f
	return null
