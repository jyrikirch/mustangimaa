extends RefCounted
## SEC-003: profile files are untrusted input (they are copied between computers).
## parse() turns raw bytes into a clean profile Dictionary or {} when anything is wrong:
## over 1 MB, not UTF-8, not a JSON object, a missing field or a value out of range.
## Unknown fields are dropped. Only plain JSON is parsed; nothing is ever loaded as a Godot resource.

const Catalog = preload("res://src/core/catalog.gd")
const MathTasks = preload("res://src/core/math_tasks.gd")

const MAX_BYTES := 1048576
const FORMAT := 1
const MAX_SECONDS := 1.0e9


static func parse(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() == 0 or bytes.size() > MAX_BYTES or not is_utf8(bytes):
		return {}
	var json := JSON.new()
	if json.parse(bytes.get_string_from_utf8()) != OK:
		return {}
	var d = json.data
	if not (d is Dictionary):
		return {}
	return sanitize(d)


## Strict UTF-8 check (no overlongs, no surrogates), so a broken file never reaches the JSON parser.
static func is_utf8(b: PackedByteArray) -> bool:
	var i := 0
	var n := b.size()
	while i < n:
		var c := b[i]
		var extra := 0
		var lo := 0x80
		var hi := 0xBF
		if c < 0x80:
			i += 1
			continue
		elif c >= 0xC2 and c <= 0xDF:
			extra = 1
		elif c >= 0xE0 and c <= 0xEF:
			extra = 2
			if c == 0xE0: lo = 0xA0
			if c == 0xED: hi = 0x9F
		elif c >= 0xF0 and c <= 0xF4:
			extra = 3
			if c == 0xF0: lo = 0x90
			if c == 0xF4: hi = 0x8F
		else:
			return false
		if i + extra >= n:
			return false
		for k in range(1, extra + 1):
			var cc := b[i + k]
			var a := lo if k == 1 else 0x80
			var z := hi if k == 1 else 0xBF
			if cc < a or cc > z:
				return false
		i += extra + 1
	return true


static func valid_name(s) -> bool:
	if typeof(s) != TYPE_STRING:
		return false
	var name: String = s
	if name.strip_edges() != name or name.is_empty() or name.length() > Catalog.NAME_MAX:
		return false
	return name_chars_ok(name)


static func name_chars_ok(name: String) -> bool:
	for i in name.length():
		var ch := name.substr(i, 1)
		if ch == " " or ch == "-":
			continue
		if ch.to_upper() == ch.to_lower():
			return false
	return true


static func _num(v, lo: float, hi: float) -> bool:
	return (typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT) and not is_nan(float(v)) and float(v) >= lo and float(v) <= hi


static func _int(v, lo: int, hi: int) -> bool:
	return _num(v, lo, hi) and float(v) == floorf(float(v))


static func _bool_array(v, max_len: int) -> bool:
	return v is Array and v.size() <= max_len and v.all(func(x): return typeof(x) == TYPE_BOOL)


## Returns the clean profile or {} when the data breaks a rule.
static func sanitize(d: Dictionary) -> Dictionary:
	if not _int(d.get("format"), FORMAT, FORMAT) or not valid_name(d.get("name")):
		return {}
	var age = d.get("age_group")
	if not Catalog.AGE_GROUPS.has(age) or not Catalog.LETTER_CASES.has(d.get("letter_case")):
		return {}
	if typeof(d.get("read_aloud")) != TYPE_BOOL:
		return {}
	var av = d.get("avatar")
	if not (av is Dictionary) or not Catalog.GENDERS.has(av.get("gender")) or not Catalog.face_ids().has(av.get("face")):
		return {}
	var horses := _horses(d.get("horses"))
	if horses.is_empty():
		return {}
	var ids := horses.map(func(h): return h["id"])
	var p := {
		"format": FORMAT, "name": d["name"], "age_group": age, "letter_case": d["letter_case"],
		"read_aloud": d["read_aloud"], "avatar": {"gender": av["gender"], "face": av["face"]}, "horses": horses,
	}
	var rem = d.get("reminder_minutes", 0)
	var loc = d.get("location", "stall")
	var hloc = d.get("horse_location", loc)
	var sel = d.get("selected_horse", ids[0])
	if not _int(rem, 0, 60) or not Catalog.REMINDER_OPTIONS.has(int(rem)) or not Catalog.PLACES.has(loc) \
			or not Catalog.PLACES.has(hloc) or not ids.has(sel):
		return {}
	p.merge({"reminder_minutes": int(rem), "location": loc, "horse_location": hloc, "selected_horse": sel})
	for k in ["last_played", "play_time"]:
		if not _num(d.get(k, 0.0), 0.0, 1.0e12):
			return {}
		p[k] = float(d.get(k, 0.0))
	var math := _math(d.get("math", {}), age)
	var rides := _rides(d, ids)
	if math.is_empty() or rides.is_empty():
		return {}
	p["math"] = math
	p.merge(rides)
	var ex = d.get("explained", [])
	if not (ex is Array) or ex.size() > 10 or not ex.all(func(x): return Catalog.EXPLAIN_TOPICS.has(x)):
		return {}
	p["explained"] = ex.duplicate()
	return p


static func _horses(v) -> Array:
	if not (v is Array) or v.size() < 1 or v.size() > 2:
		return []
	var out := []
	for h in v:
		if not (h is Dictionary):
			return []
		var id = h.get("id")
		if not (id in ["h1", "h2"]) or not (h.get("type") in ["pony", "horse"]) or not Catalog.COATS.has(h.get("coat")):
			return []
		if not (h.get("name") == "" or valid_name(h.get("name"))) or not _int(h.get("stall"), 1, 2):
			return []
		var bars = h.get("bars")
		if not (bars is Dictionary):
			return []
		var clean_bars := {}
		for b in Catalog.BARS:
			if not _num(bars.get(b), 0.0, 100.0):
				return []
			clean_bars[b] = float(bars[b])
		var treats = h.get("treats", [])
		if not (treats is Array) or treats.size() > 20 or not treats.all(func(x): return _num(x, 0.0, 1.0e12)):
			return []
		if not _num(h.get("colic_until", 0.0), 0.0, 1.0e12):
			return []
		out.append({"id": id, "type": h["type"], "name": h["name"], "coat": h["coat"], "stall": int(h["stall"]),
			"bars": clean_bars, "treats": treats.map(func(x): return float(x)), "colic_until": float(h.get("colic_until", 0.0))})
	if out.size() == 2 and out[0]["id"] == out[1]["id"]:
		return []
	return out


static func _math(m, age: String) -> Dictionary:
	if not (m is Dictionary):
		return {}
	var stage = m.get("stage", 1)
	if not _int(stage, 1, MathTasks.stage_count(age)) or not _num(m.get("stage_play_time", 0.0), 0.0, MAX_SECONDS):
		return {}
	if not _bool_array(m.get("recent", []), 10) or not _bool_array(m.get("history", []), 20):
		return {}
	if not _int(m.get("stage_solved", 0), 0, 1000000000) or not _int(m.get("solved", 0), 0, 1000000000):
		return {}
	if typeof(m.get("mixed", false)) != TYPE_BOOL:
		return {}
	return {"stage": int(stage), "stage_play_time": float(m.get("stage_play_time", 0.0)),
		"recent": m.get("recent", []).duplicate(), "history": m.get("history", []).duplicate(),
		"stage_solved": int(m.get("stage_solved", 0)), "solved": int(m.get("solved", 0)), "mixed": m.get("mixed", false)}


static func _rides(d: Dictionary, ids: Array) -> Dictionary:
	var unlocked = d.get("meadow_unlocked", false)
	var finishes = d.get("pony_finishes", 0)
	if typeof(unlocked) != TYPE_BOOL or not _int(finishes, 0, 1000000000):
		return {}
	var best = d.get("best", {})
	if not (best is Dictionary) or best.size() > 4:
		return {}
	var clean_best := {}
	for k in best:
		var parts := str(k).split("/")
		var r = best[k]
		if parts.size() != 2 or not ids.has(parts[0]) or not Catalog.COURSES.has(parts[1]) or not (r is Dictionary):
			return {}
		if not _num(r.get("time"), 0.0, 100000.0) or not _int(r.get("star_count"), 0, 3) or not _int(r.get("faults"), 0, 100000):
			return {}
		clean_best[k] = {"time": float(r["time"]), "star_count": int(r["star_count"]), "faults": int(r["faults"])}
	var awards = d.get("awards", [])
	if not (awards is Array) or awards.size() > 10:
		return {}
	var clean_awards := []
	for a in awards:
		if not (a is Dictionary) or not (a.get("type") in ["rosette", "medal", "trophy"]):
			return {}
		if not (a.get("course") in ["pony", "meadow", ""]) or not (a.get("tier") in ["", "bronze", "silver", "gold"]):
			return {}
		clean_awards.append({"type": a["type"], "course": a["course"], "tier": a["tier"]})
	return {"meadow_unlocked": unlocked, "pony_finishes": int(finishes), "best": clean_best, "awards": clean_awards}
