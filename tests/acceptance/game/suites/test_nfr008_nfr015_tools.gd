extends "res://tests/acceptance/game/scene_suite.gd"
## NFR-008 benchmark scene and NFR-015 picture set: both must run by one command, without a player and without touching
## saves. Here they run headless and short; the real numbers and pictures come from the display run on the reference PC
## (tests/acceptance/static/graphics.test.mjs checks its files when MUSTANGIMAA_BENCH or MUSTANGIMAA_LOOK is set).

const VIEWS := ["farm", "horse_close", "pony_course", "jump", "meadow_course"]
const LEVELS := ["low", "medium", "high"]
## NFR-015: picture number -> [subject, graphics quality, sample picture shown beside it].
const PICTURES := [["farm", "medium", "talu"], ["stall_panel", "medium", ""], ["horse_close", "medium", "portree"],
	["coats", "medium", "karvad"], ["paddock_gate", "medium", ""], ["brushing", "medium", ""], ["lying_horse", "medium", ""],
	["rider_side", "medium", ""], ["pony_course_saddle", "medium", "sadul"], ["jump_side", "medium", "hype"],
	["rail_falls", "medium", ""], ["meadow_course_turn", "medium", ""], ["quality_compare", "low+medium+high", ""],
	["new_player", "medium", ""], ["gate_task", "medium", "liides"], ["settings", "medium", ""]]
const VIDEO := ["walk", "trot", "canter", "clean_jump", "rail_falls"]


func define() -> void:
	test("NFR-008: one command runs the benchmark through all five views on every quality level and writes the numbers", "t_bench", false)
	test("NFR-008 / NFR-006: the benchmark and the picture command change no saves or settings and write no player names", "t_untouched", false)
	test("NFR-015: one command makes the fixed set of 16 pictures and a video of up to a minute", "t_pictures", false)


func _json(tool: String):
	var run: Dictionary = await tool_result(tool)
	if not expect(run["exists"], "NOT IMPLEMENTED: %s does not exist" % TOOLS[tool]["scene"]):
		return null
	expect(run["finished"], "%s did not end by itself in %d s" % [tool, TOOL_SECONDS])
	expect_eq(run["exit"], 0, "%s: exit code" % tool)
	if not expect(FileAccess.file_exists(run["file"]), "%s wrote no %s" % [tool, run["file"].get_file()]):
		return null
	var data = JSON.parse_string(read_text(run["file"]))
	expect(data is Dictionary, "%s: the file is not a JSON object" % tool)
	return data if data is Dictionary else null


func t_bench():
	var d = await _json("bench")
	if d == null:
		return done()
	expect(str(d.get("cpu", "")) != "", "the processor's name is missing")
	expect(d.has("gpu"), "the graphics card's name is missing")
	expect(float(d.get("start_screen_seconds", 0.0)) > 0.0, "the time to the start screen is missing")
	expect(d.get("resolution") is Array and d["resolution"].map(func(x): return int(x)) == [1920, 1080], "resolution must be [1920, 1080]")
	expect_eq(d.get("vsync"), false, "vsync (the screen's rate must not limit the speed)")
	var rows: Array = d.get("views", []) if d.get("views") is Array else []
	for level in LEVELS:
		for view in VIEWS:
			var hit := rows.filter(func(r): return r.get("view") == view and r.get("quality") == level)
			if not expect(hit.size() == 1, "one result for %s on %s expected, found %d" % [view, level, hit.size()]):
				continue
			var r: Dictionary = hit[0]
			var fps := float(r.get("avg_fps", 0.0))
			expect(fps > 0.0, "%s on %s: avg_fps" % [view, level])
			expect(float(r.get("worst1_ms", 0.0)) >= 0.99 * 1000.0 / maxf(fps, 0.001), "%s on %s: the slowest 1 %% of frames cannot be faster than the mean" % [view, level])
			expect(float(r.get("seconds", 0.0)) >= 0.95, "%s on %s lasted %s s, 1 s was asked" % [view, level, r.get("seconds")])
			if view == "jump":
				expect(int(r.get("jumps", 0)) >= 1, "%s: the horse does not jump in the jump view" % level)
			if view == "pony_course":
				expect(r.get("gaits") is Array and ["walk", "trot", "canter"].all(func(g): return r["gaits"].has(g)), "%s: Ponirada must show walk, trot and canter" % level)
	return done()


func t_untouched():
	for tool in TOOLS:
		var run: Dictionary = await tool_result(tool)
		if not expect(run["exists"], "NOT IMPLEMENTED: %s does not exist" % TOOLS[tool]["scene"]):
			continue
		var now := saved_state()
		expect(now == _shared_tools["before"], "running the tools changed the saves or settings in the game folder")
		if FileAccess.file_exists(run["file"]):
			var text := read_text(run["file"])
			var names := []
			for key in _keys(JSON.parse_string(text)):
				if key.to_lower() in ["profile", "profiles", "player", "players", "name", "nimi"]:
					names.append(key)
			expect(names.is_empty(), "%s writes player data: %s" % [tool, names])
	return done()


func _keys(v) -> Array:
	var out := []
	if v is Dictionary:
		for k in v:
			out.append(str(k))
			out.append_array(_keys(v[k]))
	elif v is Array:
		for x in v:
			out.append_array(_keys(x))
	return out


func t_pictures():
	var d = await _json("pictures")
	if d == null:
		return done()
	var list: Array = d.get("pictures", []) if d.get("pictures") is Array else []
	if expect_eq(list.size(), 16, "pictures in the set"):
		var places := {}
		for i in 16:
			var p: Dictionary = list[i]
			var want: Array = PICTURES[i]
			expect_eq(p.get("file"), "pilt-%02d.png" % (i + 1), "picture %d: file" % (i + 1))
			expect_eq(p.get("subject"), want[0], "picture %d: subject" % (i + 1))
			expect_eq(p.get("quality"), want[1], "picture %d: quality" % (i + 1))
			expect_eq(p.get("sample"), want[2], "picture %d: sample picture beside it" % (i + 1))
			var cam = p.get("camera")
			expect(cam is Dictionary and cam.get("position") is Array and cam["position"].size() == 3 and cam.get("target") is Array
				and cam["target"].size() == 3, "picture %d: fixed camera position and target" % (i + 1))
			places[str(cam)] = i
		expect(places.size() >= 11, "the pictures are taken from only %d different camera places" % places.size())
	expect(d.get("resolution") is Array and d["resolution"].map(func(x): return int(x)) == [1920, 1080], "resolution must be [1920, 1080]")
	var v = d.get("video")
	if expect(v is Dictionary, "the video is missing from the plan"):
		expect_eq(v.get("file"), "video.avi", "video file")
		expect(float(v.get("seconds", 0.0)) > 5.0 and float(v.get("seconds", 0.0)) <= 60.0, "the video lasts %s s, at most 60 allowed" % v.get("seconds"))
		for view in ["side", "saddle"]:
			expect(v.get("views") is Array and v["views"].has(view), "the video has no view from the %s" % view)
		for part in VIDEO:
			expect(v.get("parts") is Array and v["parts"].has(part), "the video does not show %s" % part)
	return done()
