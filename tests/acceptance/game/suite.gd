extends RefCounted
## Base class and helpers for the acceptance suites. Suites extend this file by path and override define().
## Tests only use the public facade documented in tests/acceptance/README.md.

const DONE := "__ACCEPTANCE_TEST_DONE__"
const BARS := ["food", "water", "energy", "clean", "mood"]
const AGE_GROUPS := ["3-4", "5-6", "7-9", "10-12", "13+"]
const SMALL := ["3-4", "5-6"]
const OLDER := ["7-9", "10-12", "13+"]
## FR-039: sizes of the 3D picture in percent. Assumption A-14: without 125 and 150 only this line changes (README, "Above 100 %").
const RESOLUTIONS := [50, 60, 75, 85, 100, 125, 150]
const WINDOW_SIZES := ["1024x576", "1280x720", "1600x900", "1920x1080", "2560x1440"]
const PARTS := ["resolution", "shadows", "smoothing", "grass"]
## What the three levels mean in the parts a parent can choose.
const LEVEL_PARTS := {"low": {"resolution": 60, "shadows": "low", "smoothing": 0, "grass": "low"},
	"medium": {"resolution": 85, "shadows": "medium", "smoothing": 4, "grass": "medium"},
	"high": {"resolution": 100, "shadows": "high", "smoothing": 4, "grass": "high"}}
const TEXTS_CSV := "res://i18n/texts.csv"
const VOICE_DIR := "res://assets/voice"

var clock_now := 1767225600.0  # 2026-01-01 00:00 UTC; tests move it forward explicitly.

var _tests: Array = []
var _problems: Array = []
var _current := ""
var _tmp := ""
var _core_path := ""
var _env_counter := 0
var _texts_cache = null


# ---------------------------------------------------------------- runner protocol

func setup_suite(tmp_dir: String, core_path: String) -> void:
	_tmp = tmp_dir
	_core_path = core_path
	DirAccess.make_dir_recursive_absolute(_tmp)


func teardown_suite() -> void:
	pass


func define() -> void:
	pass


func test(name: String, method: String, needs_core := true) -> void:
	_tests.append({"name": name, "method": method, "needs_core": needs_core})


func registered_tests() -> Array:
	return _tests


func begin_test(name: String) -> void:
	_current = name
	_problems = []
	clock_now = 1767225600.0


func end_test() -> Array:
	return _problems


func done() -> String:
	return DONE


# ---------------------------------------------------------------- assertions

func fail(msg: String) -> void:
	_problems.append(msg)


func expect(cond: bool, msg: String) -> bool:
	if not cond:
		_problems.append(msg)
	return cond


func expect_eq(actual, expected, msg: String) -> bool:
	if typeof(actual) == typeof(expected) and actual == expected:
		return true
	if (typeof(actual) == TYPE_INT or typeof(actual) == TYPE_FLOAT) and (typeof(expected) == TYPE_INT or typeof(expected) == TYPE_FLOAT):
		if is_equal_approx(float(actual), float(expected)):
			return true
	_problems.append("%s: expected <%s>, got <%s>" % [msg, str(expected), str(actual)])
	return false


func expect_near(actual, expected: float, tol: float, msg: String) -> bool:
	if actual == null or absf(float(actual) - expected) > tol:
		_problems.append("%s: expected %s ± %s, got <%s>" % [msg, expected, tol, str(actual)])
		return false
	return true


func has_problems() -> bool:
	return not _problems.is_empty()


# ---------------------------------------------------------------- environment and boot

func _now() -> float:
	return clock_now


func new_env(label := "env") -> Dictionary:
	_env_counter += 1
	var base := "%s/%s-%d" % [_tmp, label, _env_counter]
	var exe := base + "/Mustangimaa"
	var docs := base + "/Documents"
	DirAccess.make_dir_recursive_absolute(exe)
	DirAccess.make_dir_recursive_absolute(docs)
	var env := {"exe_dir": exe, "documents_dir": docs, "clock": Callable(self, "_now"), "seed": 1000 + _env_counter}
	if DisplayServer.get_name() == "headless":
		env["display"] = test_display      # with a real screen the game asks the system itself
	return env


## The screen of the tests (FR-039): full HD with a task bar of 48 pixels, and windows with a usual Windows frame.
static func test_display() -> Dictionary:
	return {"screen": Vector2i(1920, 1080), "usable": Rect2i(0, 0, 1920, 1032), "frame": {"left": 8, "top": 31, "right": 8, "bottom": 8},
		"window": (Engine.get_main_loop() as SceneTree).root.size}


## An environment whose exe folder cannot be written: its parent is a file, so no folder can be created there.
func new_unwritable_env(label := "ro") -> Dictionary:
	var env := new_env(label)
	var base: String = env["exe_dir"].get_base_dir()
	var blocker := base + "/blocker"
	write_text(blocker, "this is a file, not a folder")
	env["exe_dir"] = blocker + "/Mustangimaa"
	return env


func boot(env: Dictionary):
	var core_script = load(_core_path)
	if core_script == null:
		fail("cannot load " + _core_path)
		return null
	var core = core_script.new(env)
	core.start()
	return core


## Simulates closing the game window and starting the game again on the same folders.
func restart(core, env: Dictionary):
	core.request_quit()
	return boot(env)


func run(core, seconds: float, step := 1.0) -> void:
	var left := seconds
	while left > 0.000001:
		var s := minf(step, left)
		core.advance(s)
		left -= s


# ---------------------------------------------------------------- profiles and horses

func create(core, name: String, age := "7-9", opts := {}) -> String:
	if core.screen() == "start":
		core.begin_new_profile()
	var av: Dictionary = core.avatar_options()
	var data := {
		"name": name,
		"gender": "girl",
		"face": av["faces"][0]["id"],
		"age_group": age,
		"letter_case": "lower",
		"read_aloud": core.default_read_aloud(age),
	}
	for k in opts:
		data[k] = opts[k]
	var r: Dictionary = core.create_profile(data)
	expect(bool(r.get("ok", false)), "create_profile(%s) failed: %s" % [name, str(r)])
	return str(r.get("id", ""))


func name_horses(core) -> void:
	for id in core.horses_needing_name():
		core.name_horse(id, core.suggested_horse_name(id))
	var coats: Array = core.coat_colors()
	for h in core.horses():
		core.set_coat(h["id"], coats[0]["id"])


func horse_of_type(core, type: String) -> Dictionary:
	for h in core.horses():
		if h["type"] == type:
			return h
	fail("no horse of type " + type)
	return {}


## New profile with named horses, the big horse selected, events cleared. Returns the profile id.
func new_game(core, name: String, age := "7-9", opts := {}) -> String:
	var id := create(core, name, age, opts)
	name_horses(core)
	core.select_horse(horse_of_type(core, "horse")["id"])
	core.drain_events()
	return id


func refill(core, horse_id := "") -> void:
	var hid: String = horse_id if horse_id != "" else core.selected_horse()
	for b in BARS:
		core.debug_set_bar(hid, b, 100.0)


func set_all_bars(core, value: float, horse_id := "") -> void:
	var hid: String = horse_id if horse_id != "" else core.selected_horse()
	for b in BARS:
		core.debug_set_bar(hid, b, value)


func go(core, place: String) -> void:
	core.travel_to(place)
	_wait_location(core, place)


func lead(core, place: String) -> void:
	if core.rider_state().get("mounted", false):
		core.dismount()
	core.lead_horse_to(place)
	_wait_location(core, place)


func _wait_location(core, place: String) -> void:
	for i in 60:
		if core.location() == place:
			return
		core.advance(1.0)
	expect_eq(core.location(), place, "did not arrive within 60 s")


func finish_care(core, action: String) -> void:
	expect(core.begin_care(action), "begin_care(%s) refused" % action)
	for i in 300:
		if float(core.care_stroke(true)) >= 1.0:
			return
		core.advance(0.1)
	fail("care %s did not complete in 300 strokes" % action)


## Opens the parent gate, answers it correctly and checks that settings opened.
func open_settings(core) -> void:
	var g: Dictionary = core.open_parent_gate()
	expect(core.answer_parent_gate(str(int(g["a"]) * int(g["b"]))), "parent gate refused the right answer")
	expect_eq(core.screen(), "settings", "screen after the parent gate")


func events_of(events: Array, type: String) -> Array:
	return events.filter(func(e): return e.get("type", "") == type)


# ---------------------------------------------------------------- gate and tasks

func correct_index(task: Dictionary) -> int:
	var ch: Array = task.get("choices", [])
	for i in ch.size():
		if ch[i] == task.get("answer"):
			return i
	return -1


func wrong_index(task: Dictionary) -> int:
	var c := correct_index(task)
	var ch: Array = task.get("choices", [])
	for i in ch.size():
		if i != c:
			return i
	return -1


## Takes the selected horse from wherever it is to the paddock and asks for the gate towards dest.
func open_gate(core, dest := "arena") -> Dictionary:
	if core.location() != "paddock":
		lead(core, "paddock")
	core.lead_horse_to(dest)
	for i in 60:
		if core.screen() == "gate":
			break
		core.advance(1.0)
	expect_eq(core.screen(), "gate", "gate task did not appear")
	return core.current_task()


## Answers the task on the gate; wrong once first when first_correct is false. Returns the task.
func solve(core, first_correct := true) -> Dictionary:
	var task: Dictionary = core.current_task()
	if not first_correct:
		core.answer_choice(wrong_index(task))
	var r: Dictionary = core.answer_choice(correct_index(task))
	expect(bool(r.get("correct", false)), "right answer not accepted: %s" % str(r))
	return task


func pass_gate(core, dest := "arena", first_correct := true) -> Dictionary:
	open_gate(core, dest)
	var task := solve(core, first_correct)
	_wait_location(core, dest)
	return task


# ---------------------------------------------------------------- riding

func course_location(course_id: String) -> String:
	return "arena" if course_id == "pony" else "meadow"


func to_course(core, course_id: String) -> bool:
	var loc := course_location(course_id)
	if core.location() != loc:
		if core.rider_state().get("mounted", false):
			core.dismount()
		pass_gate(core, loc)
	if not core.rider_state().get("mounted", false):
		var m: Dictionary = core.mount()
		if not expect(bool(m.get("ok", false)), "mount refused: %s" % str(m)):
			return false
	return expect(core.start_course(course_id), "start_course(%s) refused" % course_id)


## Rides the started course. plan[i] says what to do at obstacle i: "clean", "early", "late" or "none"
## ("none" = no jump until the refusal, then clean). Returns {result, events, seconds}.
func ride(core, plan: Array, max_seconds := 900.0, dt := 0.05) -> Dictionary:
	var age: String = core.profile()["age_group"]
	var w: float = core.jump_window(age)
	var older := OLDER.has(age)
	var jumped_for := -1
	var refused := {}
	var events: Array = []
	var steering := ""
	var t := 0.0
	var last_up := -1.0
	while t < max_seconds:
		var st: Dictionary = core.ride_state()
		if not st.get("on_course", false):
			break
		var idx: int = int(st.get("obstacles_cleared", 0))
		var action: String = plan[idx] if idx < plan.size() else "clean"
		if action == "none" and refused.has(idx):
			action = "clean"
		var ti: float = float(st.get("takeoff_in", 999.0))
		if jumped_for != idx and action != "none":
			var trigger := false
			if action == "clean":
				trigger = ti <= 0.0
			elif action == "early":
				trigger = ti <= w * 1.5
			elif action == "late":
				trigger = ti <= -(w + 0.1)
			if trigger:
				core.ride_input("jump")
				jumped_for = idx
		if older:
			var diff := wrapf(float(st.get("track_heading", 0.0)) - float(st.get("heading", 0.0)), -180.0, 180.0)
			var want := ""
			if diff > 2.0:
				want = "right"
			elif diff < -2.0:
				want = "left"
			if want != steering:
				if steering != "":
					core.ride_input(steering, false)
				if want != "":
					core.ride_input(want, true)
				steering = want
			if st.get("gait", "") != "canter" and t - last_up >= 0.5:
				core.ride_input("up")
				last_up = t
		core.advance(dt)
		t += dt
		for e in core.drain_events():
			events.append(e)
			if e.get("type", "") == "refusal":
				refused[idx] = true
				jumped_for = -1
	if steering != "":
		core.ride_input(steering, false)
	return {"result": core.last_ride_result(), "events": events, "seconds": t}


## Advances until the next obstacle's ideal take-off is at most `at` seconds away, then presses jump.
## Returns the jump event (or {}).
func jump_at(core, at: float, dt := 0.01) -> Dictionary:
	var age: String = core.profile()["age_group"]
	var older := OLDER.has(age)
	var t := 0.0
	var last_up := -1.0
	while t < 300.0:
		var st: Dictionary = core.ride_state()
		if older and st.get("gait", "") != "canter" and t - last_up >= 0.5:
			core.ride_input("up")
			last_up = t
		if float(st.get("takeoff_in", 999.0)) <= at:
			break
		core.advance(dt)
		t += dt
	core.drain_events()
	var target := int(core.ride_state().get("obstacles_cleared", 0))
	core.ride_input("jump")
	var ev := {}
	for i in 1000:
		core.advance(dt)
		for e in core.drain_events():
			if e.get("type", "") == "jump" and ev.is_empty():
				ev = e
		# Return once the obstacle is behind the horse, so the next call aims at the next obstacle.
		if not ev.is_empty() and int(core.ride_state().get("obstacles_cleared", 0)) > target:
			return ev
	if ev.is_empty():
		fail("no jump event after pressing jump")
	else:
		fail("the obstacle was not passed after the jump")
	return ev


func end_ride_via_pause(core) -> void:
	core.pause()
	core.pause_select("end_ride")


# ---------------------------------------------------------------- files

func read_text(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func write_text(path: String, content: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		fail("cannot write " + path)
		return
	f.store_string(content)
	f.close()


func write_bytes(path: String, data: PackedByteArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		fail("cannot write " + path)
		return
	f.store_buffer(data)
	f.close()


func files_in(dir: String) -> Array:
	var d := DirAccess.open(dir)
	if d == null:
		return []
	d.include_hidden = true
	var out: Array = []
	for f in d.get_files():
		out.append(f)
	out.sort()
	return out


## Every file below dir, as absolute paths.
func all_files(dir: String) -> Array:
	var out: Array = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	d.include_hidden = true
	for f in d.get_files():
		out.append(dir + "/" + f)
	for sub in d.get_directories():
		out.append_array(all_files(dir + "/" + sub))
	return out


func copy_dir(src: String, dst: String) -> void:
	DirAccess.make_dir_recursive_absolute(dst)
	var d := DirAccess.open(src)
	if d == null:
		fail("cannot open " + src)
		return
	d.include_hidden = true
	for f in d.get_files():
		DirAccess.copy_absolute(src + "/" + f, dst + "/" + f)
	for sub in d.get_directories():
		copy_dir(src + "/" + sub, dst + "/" + sub)


## Copies the save folder of a running game into a fresh environment (as if the PC lost power now),
## boots it and opens the profile. Returns the new core.
func snapshot_boot(core, profile_id: String):
	var env := new_env("snap")
	copy_dir(core.save_dir(), env["exe_dir"] + "/save")
	var c2 = boot(env)
	expect(c2.select_profile(profile_id), "profile %s not loadable from the copied save folder" % profile_id)
	return c2


func json_files(dir: String) -> Array:
	return files_in(dir).filter(func(f): return f.ends_with(".json"))


func contains_value(v, needle) -> bool:
	if typeof(v) == typeof(needle) and v == needle:
		return true
	if v is Dictionary:
		for k in v:
			if contains_value(v[k], needle):
				return true
	elif v is Array:
		for x in v:
			if contains_value(x, needle):
				return true
	return false


## The profile file (absolute path) in save_dir whose JSON contains the string `name`.
func profile_file(save_dir: String, name: String) -> String:
	for f in json_files(save_dir):
		var data = JSON.parse_string(read_text(save_dir + "/" + f))
		if data != null and contains_value(data, name):
			return save_dir + "/" + f
	fail("no profile file containing %s in %s" % [name, save_dir])
	return ""


## Returns a copy of v where every number equal to target (±0.001) is replaced, and the count of replacements.
func replace_number(v, target: float, replacement) -> Array:
	if (typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT) and absf(float(v) - target) < 0.001:
		return [replacement, 1]
	if v is Dictionary:
		var n := 0
		var out := {}
		for k in v:
			var r := replace_number(v[k], target, replacement)
			out[k] = r[0]
			n += r[1]
		return [out, n]
	if v is Array:
		var n2 := 0
		var out2: Array = []
		for x in v:
			var r2 := replace_number(x, target, replacement)
			out2.append(r2[0])
			n2 += r2[1]
		return [out2, n2]
	return [v, 0]


func replace_string(v, target: String, replacement) -> Array:
	if typeof(v) == TYPE_STRING and v == target:
		return [replacement, 1]
	if v is Dictionary:
		var n := 0
		var out := {}
		for k in v:
			var r := replace_string(v[k], target, replacement)
			out[k] = r[0]
			n += r[1]
		return [out, n]
	if v is Array:
		var n2 := 0
		var out2: Array = []
		for x in v:
			var r2 := replace_string(x, target, replacement)
			out2.append(r2[0])
			n2 += r2[1]
		return [out2, n2]
	return [v, 0]


# ---------------------------------------------------------------- texts and voice

## key -> Estonian text, from the one translation file.
func texts() -> Dictionary:
	if _texts_cache != null:
		return _texts_cache
	var out := {}
	var f := FileAccess.open(TEXTS_CSV, FileAccess.READ)
	if f == null:
		fail("missing " + TEXTS_CSV)
		return out
	var header := f.get_csv_line()
	var col := header.find("et")
	if col < 0:
		fail("texts.csv has no 'et' column")
		return out
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() > col and row[0] != "":
			out[row[0]] = row[col]
	_texts_cache = out
	return out


func voice_file(key: String) -> String:
	for ext in ["ogg", "wav", "mp3"]:
		var p := "%s/%s.%s" % [VOICE_DIR, key, ext]
		if FileAccess.file_exists(p):
			return p
	return ""


func expect_text_key(key, what: String) -> void:
	if not expect(typeof(key) == TYPE_STRING and key != "", "%s: empty text key" % what):
		return
	expect(texts().has(key), "%s: key %s not in texts.csv" % [what, key])
	expect(voice_file(key) != "", "%s: key %s has no voice file" % [what, key])


func audio_length(path: String) -> float:
	if path.ends_with(".ogg"):
		var s = AudioStreamOggVorbis.load_from_file(ProjectSettings.globalize_path(path))
		if s != null:
			return s.get_length()
	var res = load(path)
	if res is AudioStream:
		return res.get_length()
	return -1.0
