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


## FR-012 AC-2: the worked solution as speech keys.
static func solution_steps(t: Dictionary) -> Array:
	if t.get("kind") == "arith":
		var o: Array = t["operands"]
		var op_key: String = {"+": "op.plus", "-": "op.minus", "*": "op.times", "/": "op.divided"}[t["op"]]
		return MathTasks.number_speech(int(o[0])) + [op_key] + MathTasks.number_speech(int(o[1])) \
			+ ["word.equals"] + MathTasks.number_speech(int(t["answer"]))
	return ["gate.solution_is"] + MathTasks.answer_speech(t)


## Typed answer -> value comparable with the task answer, or null when it is not an answer at all.
static func parse_typed(text: String, t: Dictionary):
	var s := text.strip_edges().replace(",", ".")
	if t.get("kind") == "clock":
		var re := RegEx.create_from_string("^(\\d{1,2})[:.](\\d{2})$")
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
