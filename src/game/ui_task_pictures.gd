extends RefCounted
## Pictures of the gate tasks that are made from the task itself: the clock face of a clock task (FR-010, stage 7-9/6)
## and the picture hints (FR-011 AC-3), which show the task as dots or as strips cut into parts. Pure: no nodes, so the
## unit tests can check what a hint says.

const NUMBER := "res://assets/ui/numbers/%d.svg"
const SHAPE := "res://assets/ui/shapes/%s.svg"
const HOURS_AT := 0.345        # how far from the middle of the clock the hours stand, as a part of its width
const INK := "#4a6378"         # the lines of the clock
const HAND := "#1b78bd"        # its long hand
const FULL := "#e8552f"        # the part the question is about, in the colour of the dots
const REST := "#71869a"        # the whole and its other parts
const STRIP := 700.0           # pixels of a whole strip
const PART_MIN := 40.0
const HEIGHT := 42.0
const BIG_UNIT := {"cm": 100, "m": 100, "g": 1000, "kg": 1000, "min": 60, "h": 60}
const SMALL_NAME := {"cm": "cm", "m": "cm", "g": "g", "kg": "g", "min": "min", "h": "min"}


## The hint of a task as rows of {picture: Texture2D or null, text: String}. Empty only for a clock, whose hint is on its
## face (clock() with marked).
static func hint(t: Dictionary) -> Array:
	var o: Array = t["operands"]
	if t["kind"] == "shape":      # "the same as": the shape once more, without words
		var shape := {"picture": load(SHAPE % t["answer"]), "text": ""}
		return [[shape, {"picture": null, "text": "="}, shape]]
	if t["input_mode"] == "choice3":      # ages 3-6: the numbers once more as dots
		return [o.map(_dots)]
	match str(t["kind"]):
		"arith":
			return _arith(int(o[0]), t["op"], int(o[1]))
		"money":
			return _whole_and_parts(_euros(o[0]), [[o[1], _euros(o[1]), REST], [int(o[0]) - int(o[1]), "?", FULL]])
		"fraction":
			return _whole_and_parts(str(o[1]), range(o[0]).map(func(i): return [1, "?" if i == 0 else "", FULL if i == 0 else REST]))
		"percent":
			return _percent(int(o[0]), str(o[1]), t["op"])
		"units":
			var many := int(o[0]) / int(BIG_UNIT[o[1]]) if int(o[0]) >= 60 else int(o[0])
			var one := "%d %s" % [BIG_UNIT[o[1]], SMALL_NAME[o[1]]]
			return _whole_and_parts("%d %s" % [o[0], o[1]], range(many).map(func(_i): return [1, one, FULL]))
		"profit":
			return _whole_and_parts(str(o[0]), [[o[1], str(o[1]), REST], [o[2], str(o[2]), REST], [t["answer"], "?", FULL]])
		"budget":
			var shown := mini(int(t["answer"]), 6)
			var parts := range(shown).map(func(_i): return [1, str(o[1]), FULL])
			return _whole_and_parts(str(o[0]), parts + ([[1, "…", REST]] if int(o[0]) > shown * int(o[1]) else []))
		"equation":
			if t["op"] == "x+a=b":
				return _whole_and_parts(str(o[1]), [[t["answer"], "?", FULL], [o[0], str(o[0]), REST]])
			return _whole_and_parts(str(o[1]), range(o[0]).map(func(_i): return [1, "?", FULL]))
	return []


## Numbers up to 100 as tens and ones; times and division as groups of the same size.
static func _arith(a: int, op: String, b: int) -> Array:
	match op:
		"*":
			return [range(a).map(func(_i): return _dots(b))] if a > 0 else [[_dots(0)]]
		"/":
			return [range(a / b).map(func(_i): return _dots(b))]
	return [_tens(a), [{"picture": null, "text": "+" if op == "+" else "−"}] + _tens(b)]


static func _tens(n: int) -> Array:
	var out := range(n / 10).map(func(_i): return _dots(10))
	if n % 10 > 0 or n == 0:
		out.append(_dots(n % 10))
	return out


static func _dots(n) -> Dictionary:
	return {"picture": load(NUMBER % int(n)), "text": ""}


static func _euros(cents) -> String:
	return "%d,%02d €" % [int(cents) / 100, int(cents) % 100]


## The whole is cut into equal parts, for example 25 % = one of four.
static func _percent(p: int, base: String, op: String) -> Array:
	var step := 100
	while p % step != 0 or 100 % step != 0:
		step -= 1
	var n := 100 / step
	var some := p / step
	var one := "%d %%" % step if n <= 10 else ""
	var parts := range(n).map(func(i): return [1, one, FULL if (i < some) == (op == "percent_of") else REST])
	if op == "increase":
		parts = range(n + some).map(func(_i): return [1, one, FULL])
	return _whole_and_parts(base, parts)


## A strip with the whole on it and under it the same strip in parts: [weight, text, colour].
static func _whole_and_parts(whole: String, parts: Array) -> Array:
	var sum := 0.0
	for p in parts:
		sum += float(p[0])
	return [[{"picture": _strip(STRIP, REST), "text": whole}],
		parts.map(func(p): return {"picture": _strip(maxf(PART_MIN, STRIP * float(p[0]) / maxf(sum, 1.0)), p[2]), "text": p[1]})]


static func _strip(width: float, color: String) -> Texture2D:
	return _drawn(Vector2(width, HEIGHT), "<rect x=\"1\" y=\"1\" width=\"%.1f\" height=\"%.1f\" rx=\"14\" fill=\"%s\"/>" % [width - 2.0, HEIGHT - 2.0, color])


## The face of a clock with its two hands. marked (the hint): the way of the minute hand since the full hour is coloured, or
## at a full hour the number the short hand points to.
static func clock(h: int, m: int, marked: bool) -> Texture2D:
	var body := "<circle cx=\"100\" cy=\"100\" r=\"95\" fill=\"#ffffff\" stroke=\"%s\" stroke-width=\"7\"/>" % INK
	if marked and m == 0:
		var at := _on_face(h * 30.0, 200.0 * HOURS_AT)
		body += "<circle cx=\"%.1f\" cy=\"%.1f\" r=\"17\" fill=\"%s\" fill-opacity=\"0.4\"/>" % [at.x, at.y, FULL]
	elif marked:
		var to := _on_face(m * 6.0, 57.0)
		body += "<path d=\"M100 100 L100 43 A57 57 0 %d 1 %.1f %.1f Z\" fill=\"%s\" fill-opacity=\"0.4\"/>" % [int(m > 30), to.x, to.y, FULL]
	for i in 12:
		var from := _on_face(i * 30.0, 78.0 if i % 3 == 0 else 83.0)
		var end := _on_face(i * 30.0, 91.0)
		body += _hand(from, end, 7.0 if i % 3 == 0 else 4.0, INK)
	body += _hand(Vector2(100, 100), _on_face(h * 30.0 + m * 0.5, 36.0), 11.0, INK)
	body += _hand(Vector2(100, 100), _on_face(m * 6.0, 57.0), 6.0, HAND)
	return _drawn(Vector2(200, 200), body + "<circle cx=\"100\" cy=\"100\" r=\"8\" fill=\"%s\"/>" % INK)


static func _on_face(degrees: float, r: float) -> Vector2:
	return Vector2(100, 100) + Vector2.UP.rotated(deg_to_rad(degrees)) * r


static func _hand(a: Vector2, b: Vector2, width: float, color: String) -> String:
	return "<path d=\"M%.1f %.1f L%.1f %.1f\" stroke=\"%s\" stroke-width=\"%.1f\" stroke-linecap=\"round\"/>" % [a.x, a.y, b.x, b.y, color, width]


static func _drawn(size: Vector2, body: String) -> Texture2D:
	var img := Image.new()
	img.load_svg_from_string("<svg width=\"%.0f\" height=\"%.0f\" viewBox=\"0 0 %.0f %.0f\">%s</svg>" % [
		size.x, size.y, size.x, size.y, body])
	return ImageTexture.create_from_image(img)
