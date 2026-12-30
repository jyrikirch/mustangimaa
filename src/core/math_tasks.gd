extends RefCounted
## FR-010 task generator: ordered math stages per age group. Pure: all randomness comes from the rng argument.

const Catalog = preload("res://src/core/catalog.gd")

const STAGES := {"3-4": 4, "5-6": 4, "7-9": 6, "10-12": 4, "13+": 4}
const ITEMS := ["apple", "carrot", "horseshoe"]
const SHAPES := ["circle", "square", "triangle", "star", "heart"]
const UNIT_PAIRS := [["cm", "m", 0.01], ["m", "cm", 100.0], ["g", "kg", 0.001], ["kg", "g", 1000.0],
	["min", "h", 1.0 / 60.0], ["h", "min", 60.0]]
const NUMBER_PICTURES := "res://assets/ui/numbers/%d.svg"
const SHAPE_PICTURES := "res://assets/ui/shapes/%s.svg"


static func stage_count(age_group: String) -> int:
	return int(STAGES.get(age_group, 0))


static func stage_name_key(age_group: String, stage: int) -> String:
	return "stage.%s.%d" % [age_group, stage]


## One task of the stage. Fields are described in tests/acceptance/README.md.
static func generate(age_group: String, stage: int, rng: RandomNumberGenerator) -> Dictionary:
	var t := {"age_group": age_group, "stage": stage, "kind": "", "op": "", "operands": [], "answer": 0,
		"choices": [], "choice_pictures": [], "item_groups": [], "item": "", "hint": false, "speech": [],
		"input_mode": "choice3" if Catalog.is_small(age_group) else "type_or_choice4"}
	match "%s/%d" % [age_group, stage]:
		"3-4/1": _count(t, 1, 3, rng)
		"3-4/2": _count(t, 1, 5, rng)
		"3-4/3": _compare(t, rng)
		"3-4/4": _shape(t, rng)
		"5-6/1": _arith_plus(t, 5, rng)
		"5-6/2": _arith_plus_minus(t, 5, rng)
		"5-6/3": _arith_plus_minus(t, 10, rng)
		"5-6/4": _count(t, 1, 20, rng)
		"7-9/1": _arith_plus_minus(t, 20, rng)
		"7-9/2": _arith_plus_minus(t, 100, rng)
		"7-9/3": _times(t, [2, 5, 10], rng)
		"7-9/4": _times(t, [], rng)
		"7-9/5": _money(t, rng)
		"7-9/6": _clock(t, rng)
		"10-12/1": _times_divide(t, rng)
		"10-12/2": _fraction(t, rng)
		"10-12/3": _percent(t, [10, 20, 25, 50], ["percent_of", "discount"], 200, rng)
		"10-12/4": _units(t, rng)
		"13+/1": _percent(t, [5, 10, 15, 20, 25, 30, 40, 50, 75], ["percent_of", "discount", "increase"], 1000, rng)
		"13+/2": _profit(t, rng)
		"13+/3": _budget(t, rng)
		"13+/4": _equation(t, rng)
		_:
			return {}
	if t["choices"].is_empty():
		var small := Catalog.is_small(age_group)
		t["choices"] = number_choices(int(t["answer"]), 3 if small else 4, rng, 20 if small else 1000000)
	if Catalog.is_small(age_group) and t["choice_pictures"].is_empty():
		t["choice_pictures"] = t["choices"].map(func(c): return NUMBER_PICTURES % clampi(int(c), 0, 20))
	return t


## Speech keys that read the number n (0-999999) with the num.* texts.
static func number_speech(n: int) -> Array:
	if n < 0:
		return ["op.minus"] + number_speech(-n)
	if n <= 1000:
		return ["num.%d" % n]
	var thousands := n / 1000
	var rest := n % 1000
	var out: Array = ["num.1000"] if thousands == 1 else number_speech(thousands) + ["num.1000"]
	if rest > 0:
		out.append("num.%d" % rest)
	return out


## Speech keys of the answer, used for the step-by-step solution (FR-012 AC-2).
static func answer_speech(t: Dictionary) -> Array:
	match str(t.get("kind", "")):
		"shape":
			return ["shape.%s" % t["answer"]]
		"clock":
			return clock_speech(int(t["answer"]["h"]), int(t["answer"]["m"]))
		"money":
			return number_speech(int(t["answer"])) + ["word.cents"]
	return number_speech(int(t["answer"]))


static func clock_speech(h: int, m: int) -> Array:
	var next := h % 12 + 1
	match m:
		15: return ["clock.quarter", "num.%d" % next]
		30: return ["clock.half", "num.%d" % next]
		45: return ["clock.three_quarters", "num.%d" % next]
	return ["word.clock", "num.%d" % h]


## n distinct non-negative numbers including answer, shuffled.
static func number_choices(answer: int, n: int, rng: RandomNumberGenerator, max_value := 1000000) -> Array:
	var out := [answer]
	var steps := [1, 2, 3, 4, 5, 10]
	if answer >= 50:
		steps = [10, 20, 5, 30, 1, 50]
	var tries := 0
	while out.size() < n and tries < 200:
		tries += 1
		var d: int = steps[rng.randi_range(0, steps.size() - 1)] * (1 if rng.randf() < 0.5 else -1)
		var c := answer + d
		if c >= 0 and c <= max_value and not out.has(c):
			out.append(c)
	var k := 0
	while out.size() < n:
		if not out.has(k):
			out.append(k)
		k += 1
	return _shuffled(out, rng)


static func _shuffled(a: Array, rng: RandomNumberGenerator) -> Array:
	var out := a.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = out[i]
		out[i] = out[j]
		out[j] = tmp
	return out


static func _pick(a: Array, rng: RandomNumberGenerator):
	return a[rng.randi_range(0, a.size() - 1)]


# ---------------------------------------------------------------- 3-4 and 5-6 (pictures)

static func _count(t: Dictionary, lo: int, hi: int, rng: RandomNumberGenerator) -> void:
	var n := rng.randi_range(lo, hi)
	var item: String = _pick(ITEMS, rng)
	t.merge({"kind": "count", "op": "count", "operands": [n], "answer": n, "item_groups": [n], "item": item,
		"speech": ["task.count.%s" % item]}, true)
	if hi <= 5:
		var pool := range(1, 6).filter(func(x): return x != n)
		t["choices"] = _shuffled([n] + _shuffled(pool, rng).slice(0, 2), rng)


static func _compare(t: Dictionary, rng: RandomNumberGenerator) -> void:
	var a := rng.randi_range(1, 5)
	var b := rng.randi_range(1, 4)
	if b >= a:
		b += 1
	var big := maxi(a, b)
	var others := range(0, big).filter(func(x): return x != a and x != b)
	var c: int = _pick(others, rng)
	var item: String = _pick(ITEMS, rng)
	t.merge({"kind": "compare", "op": "max", "operands": [a, b], "answer": big, "item_groups": [a, b],
		"item": item, "choices": _shuffled([a, b, c], rng), "speech": ["task.compare.%s" % item]}, true)


static func _shape(t: Dictionary, rng: RandomNumberGenerator) -> void:
	var s: String = _pick(SHAPES, rng)
	var others := _shuffled(SHAPES.filter(func(x): return x != s), rng).slice(0, 2)
	var choices := _shuffled([s] + others, rng)
	t.merge({"kind": "shape", "op": "match", "operands": [s], "answer": s, "choices": choices,
		"choice_pictures": choices.map(func(c): return SHAPE_PICTURES % c),
		"speech": ["task.shape", "shape.%s" % s]}, true)


static func _arith(t: Dictionary, a: int, op: String, b: int) -> void:
	var ans := 0
	match op:
		"+": ans = a + b
		"-": ans = a - b
		"*": ans = a * b
		"/": ans = a / b
	var op_key: String = {"+": "op.plus", "-": "op.minus", "*": "op.times", "/": "op.divided"}[op]
	var speech := number_speech(a) + [op_key] + number_speech(b) + ["word.equals", "task.how_much"]
	t.merge({"kind": "arith", "op": op, "operands": [a, b], "answer": ans, "speech": speech}, true)
	if Catalog.is_small(t["age_group"]):
		t["item_groups"] = [a, b]
		t["item"] = "apple"


static func _arith_plus(t: Dictionary, hi: int, rng: RandomNumberGenerator) -> void:
	var s := rng.randi_range(1, hi)
	var a := rng.randi_range(0, s)
	_arith(t, a, "+", s - a)


static func _arith_plus_minus(t: Dictionary, hi: int, rng: RandomNumberGenerator) -> void:
	if rng.randf() < 0.5:
		_arith_plus(t, hi, rng)
		return
	var a := rng.randi_range(1, hi)
	_arith(t, a, "-", rng.randi_range(0, a))


static func _times(t: Dictionary, fixed: Array, rng: RandomNumberGenerator) -> void:
	var a: int = _pick(fixed, rng) if not fixed.is_empty() else rng.randi_range(0, 10)
	var b := rng.randi_range(0, 10)
	if rng.randf() < 0.5:
		_arith(t, a, "*", b)
	else:
		_arith(t, b, "*", a)


static func _times_divide(t: Dictionary, rng: RandomNumberGenerator) -> void:
	var a := rng.randi_range(1, 10)
	var b := rng.randi_range(1, 10)
	if rng.randf() < 0.5:
		_arith(t, a, "*", b)
	else:
		_arith(t, a * b, "/", b)


# ---------------------------------------------------------------- 7-9 money and clock

static func _money(t: Dictionary, rng: RandomNumberGenerator) -> void:
	var pay: int = _pick([1, 2, 5], rng)
	var price := rng.randi_range(1, pay * 10 - 1) * 10
	var item: String = _pick(ITEMS, rng)
	var speech: Array = ["task.money.have"] + number_speech(pay) + ["word.euro" if pay == 1 else "word.euros"]
	speech.append("task.money.costs.%s" % item)
	if price >= 100:
		speech += number_speech(price / 100) + ["word.euro" if price / 100 == 1 else "word.euros"]
	if price % 100 > 0:
		speech += number_speech(price % 100) + ["word.cents"]
	speech.append("task.money.change")
	t.merge({"kind": "money", "op": "change", "operands": [pay * 100, price], "answer": pay * 100 - price,
		"item": item, "speech": speech}, true)
	var ch := [pay * 100 - price]
	for d in _shuffled([-20, -10, 10, 20, 50, -50, 100], rng):
		var c: int = ch[0] + d
		if c >= 0 and not ch.has(c) and ch.size() < 4:
			ch.append(c)
	t["choices"] = _shuffled(ch, rng)


static func _clock(t: Dictionary, rng: RandomNumberGenerator) -> void:
	var h := rng.randi_range(1, 12)
	var m: int = _pick([0, 15, 30, 45], rng)
	var ans := {"h": h, "m": m}
	var ch: Array = [ans]
	var variants := [{"h": h % 12 + 1, "m": m}, {"h": h, "m": (m + 15) % 60}, {"h": h, "m": (m + 30) % 60},
		{"h": (h + 10) % 12 + 1, "m": m}, {"h": h % 12 + 1, "m": (m + 45) % 60}]
	for v in _shuffled(variants, rng):
		if not ch.has(v) and ch.size() < 4:
			ch.append(v)
	t.merge({"kind": "clock", "op": "read", "operands": [h, m], "answer": ans, "choices": _shuffled(ch, rng),
		"speech": ["task.clock"]}, true)


# ---------------------------------------------------------------- 10-12 and 13+

static func _fraction(t: Dictionary, rng: RandomNumberGenerator) -> void:
	var d: int = _pick([2, 3, 4], rng)
	var k := rng.randi_range(1, 10)
	t.merge({"kind": "fraction", "op": "part", "operands": [d, d * k], "answer": k,
		"speech": ["task.fraction.%d" % d] + number_speech(d * k)}, true)


static func _percent(t: Dictionary, percents: Array, ops: Array, max_base: int, rng: RandomNumberGenerator) -> void:
	var p: int = _pick(percents, rng)
	var base := rng.randi_range(1, max_base / 20) * 20
	var part := base * p / 100
	var op: String = _pick(ops, rng)
	var ans := part
	var speech: Array = []
	match op:
		"percent_of":
			speech = ["task.percent_of"] + number_speech(p) + ["word.percent", "word.of_number"] + number_speech(base)
		"discount":
			ans = base - part
			speech = ["task.price"] + number_speech(base) + ["word.euros", "task.discount"] + number_speech(p) \
				+ ["word.percent", "task.new_price"]
		"increase":
			ans = base + part
			speech = ["task.price"] + number_speech(base) + ["word.euros", "task.increase"] + number_speech(p) \
				+ ["word.percent", "task.new_price"]
	t.merge({"kind": "percent", "op": op, "operands": [p, base], "answer": ans, "speech": speech}, true)


static func _units(t: Dictionary, rng: RandomNumberGenerator) -> void:
	var pair: Array = _pick(UNIT_PAIRS, rng)
	var k := rng.randi_range(2, 9)
	var value: int = k
	match pair[0]:
		"cm": value = k * 100
		"g": value = k * 1000
		"min": value = k * 60
	var ans := int(round(value * float(pair[2])))
	var speech: Array = ["task.units.how_many", "unit.%s" % pair[1], "word.is"] + number_speech(value) \
		+ ["unit.%s" % pair[0]]
	t.merge({"kind": "units", "op": "convert", "operands": [value, pair[0], pair[1]], "answer": ans,
		"speech": speech}, true)


static func _profit(t: Dictionary, rng: RandomNumberGenerator) -> void:
	var purchase := rng.randi_range(5, 50) * 10
	var costs := rng.randi_range(0, 20) * 5
	var profit := rng.randi_range(2, 60) * 5
	var sale := purchase + costs + profit
	var speech: Array = ["task.profit.sold"] + number_speech(sale) + ["word.euros", "task.profit.bought"] \
		+ number_speech(purchase) + ["word.euros", "task.profit.costs"] + number_speech(costs) \
		+ ["word.euros", "task.profit.question"]
	t.merge({"kind": "profit", "op": "profit", "operands": [sale, purchase, costs], "answer": profit,
		"speech": speech}, true)


static func _budget(t: Dictionary, rng: RandomNumberGenerator) -> void:
	var price := rng.randi_range(2, 50)
	var money := rng.randi_range(price, 500)
	var speech: Array = ["task.budget.have"] + number_speech(money) + ["word.euros", "task.budget.price"] \
		+ number_speech(price) + ["word.euros", "task.budget.question"]
	t.merge({"kind": "budget", "op": "floor_div", "operands": [money, price], "answer": money / price,
		"speech": speech}, true)


static func _equation(t: Dictionary, rng: RandomNumberGenerator) -> void:
	if rng.randf() < 0.5:
		var a := rng.randi_range(1, 50)
		var x := rng.randi_range(0, 50)
		t.merge({"kind": "equation", "op": "x+a=b", "operands": [a, x + a], "answer": x,
			"speech": ["word.x", "op.plus"] + number_speech(a) + ["word.equals"] + number_speech(x + a) + ["task.find_x"]}, true)
	else:
		var a2 := rng.randi_range(2, 12)
		var x2 := rng.randi_range(1, 12)
		t.merge({"kind": "equation", "op": "a*x=b", "operands": [a2, a2 * x2], "answer": x2,
			"speech": number_speech(a2) + ["op.times", "word.x", "word.equals"] + number_speech(a2 * x2) + ["task.find_x"]}, true)
