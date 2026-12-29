extends "res://tests/acceptance/game/suite.gd"
## FR-039: the rules of the parent's own graphics choices, on the logic facade: what is offered on which screen, how the levels
## and "oma" go together, what is saved, and what a damaged or foreign seaded.json leads to.

const FRAME := {"left": 8, "top": 31, "right": 8, "bottom": 8}
const OWN := {"resolution": 75, "shadows": "off", "smoothing": 2, "grass": "low"}

var _screen := {}      # what the config "display" answers


func define() -> void:
	test("FR-039 / AC-3: resolutions are offered with their size in pixels, over 100 % only up to a width of 3840, in a window by the window", "t_resolutions")
	test("FR-039 / AC-2: changing one part makes the level \"oma\" and leaves the other parts as they were, also when older own choices exist", "t_one_part")
	test("FR-039 / AC-4: a level sets all four parts at once, and \"oma\" brings back the last own choices, or begins with the level that holds", "t_levels")
	test("FR-039 / AC-5: window sizes that fit the work area are offered, the first is the largest one, and the whole window lies inside; a very small screen gets a smaller window", "t_windows")
	test("FR-039 / AC-6: the choices are kept in seaded.json, for all players and after a new start, and not in the player's file", "t_kept")
	test("FR-039 / AC-6: a missing or damaged seaded.json and every value that is not allowed give the usual value, and the game starts", "t_damaged")
	test("FR-039 / AC-6: on another computer a window or a resolution that does not suit becomes the largest that does", "t_other_computer")
	test("FR-039: the choices are behind the parent's gate and take only what is offered", "t_refused")


func _shown() -> Dictionary:
	return _screen


func _use(screen: Vector2i, usable := Rect2i(), window := Vector2i.ZERO) -> void:
	_screen = {"screen": screen, "usable": usable if usable.has_area() else Rect2i(Vector2i.ZERO, screen - Vector2i(0, 48)), "frame": FRAME, "window": window}


func _env() -> Dictionary:
	if _screen.is_empty():
		_use(Vector2i(1920, 1080))
	var env := new_env()
	env["display"] = _shown
	return env


func begin_test(name: String) -> void:
	super(name)
	_screen = {}


## A started game with the settings open, or null when the facade has no graphics page yet.
func _open(env: Dictionary, name := "Mari"):
	var core = boot(env)
	var missing := ["open_graphics", "close_graphics", "graphics_options", "window_rect"].filter(func(m): return not core.has_method(m))
	if not expect(missing.is_empty(), "NOT IMPLEMENTED: core.gd has no method %s" % [missing]):
		return null
	if core.start_screen()["profiles"].is_empty():
		new_game(core, name, "7-9")
	open_settings(core)
	return core


func _parts(core) -> Dictionary:
	var s: Dictionary = core.settings()
	var out := {}
	for p in PARTS:
		out[p] = int(s[p]) if s.get(p) is float else s.get(p)
	return out


func _choose(core, values: Dictionary) -> void:
	for k in values:
		expect(core.set_setting(k, values[k]), "%s = %s is refused" % [k, values[k]])


func t_resolutions():
	for c in [[Vector2i(1920, 1080), 150], [Vector2i(1366, 768), 150], [Vector2i(2560, 1440), 150], [Vector2i(3072, 1728), 125], [Vector2i(3440, 1440), 100], [Vector2i(3840, 2160), 100]]:
		_use(c[0])
		var core = _open(_env())
		if core == null:
			return done()
		var offered: Array = core.graphics_options()["resolution"]
		expect_eq(offered.map(func(o): return int(o["value"])), RESOLUTIONS.filter(func(r): return r <= c[1]), "resolutions offered on %s" % c[0])
		for o in offered:
			var want := Vector2(c[0]) * float(o["value"]) / 100.0
			expect((Vector2(o["size"]) - want).abs() <= Vector2.ONE, "%s %% of %s is given as %s" % [o["value"], c[0], o["size"]])
		core.request_quit()
	# In a window its own size counts, also after it was dragged larger.
	_use(Vector2i(3840, 2160), Rect2i(), Vector2i(1280, 720))
	var core = _open(_env())
	core.set_setting("fullscreen", false)
	for size in [Vector2i(1280, 720), Vector2i(1500, 900)]:
		_screen["window"] = size
		var offered: Array = core.graphics_options()["resolution"]
		expect_eq(offered.map(func(o): return int(o["value"])), RESOLUTIONS, "resolutions offered in a window of %s" % size)
		var half: Array = offered.filter(func(o): return int(o["value"]) == 50)
		expect(not half.is_empty() and Vector2i(half[0]["size"]) == size / 2, "50 %% of a window of %s" % size)
	return done()


func t_one_part():
	for level in LEVEL_PARTS:
		for part in PARTS:
			var core = _open(_env())
			if core == null:
				return done()
			_choose(core, {"resolution": 50, "shadows": "low", "smoothing": 2, "grass": "low"})      # older own choices
			_choose(core, {"graphics_quality": level})
			expect_eq(_parts(core), LEVEL_PARTS[level], "the parts of %s" % level)
			var to = {"resolution": 75, "shadows": "off", "smoothing": 2, "grass": "low" if level != "low" else "high"}[part]
			_choose(core, {part: to})
			var want: Dictionary = LEVEL_PARTS[level].duplicate()
			want[part] = to
			expect_eq(_parts(core), want, "%s, then %s = %s" % [level, part, to])
			expect_eq(core.settings()["graphics_quality"], "custom", "%s, then %s = %s: the level" % [level, part, to])
			core.request_quit()
	return done()


func t_levels():
	for level in LEVEL_PARTS:
		var core = _open(_env())
		if core == null:
			return done()
		_choose(core, {"graphics_quality": level})
		_choose(core, {"graphics_quality": "custom"})
		expect_eq(_parts(core), LEVEL_PARTS[level], "\"oma\" chosen at %s, with no own choices yet" % level)
		_choose(core, OWN)
		expect_eq(_parts(core), OWN, "the own choices")
		for other in LEVEL_PARTS:
			_choose(core, {"graphics_quality": other})
			expect_eq(_parts(core), LEVEL_PARTS[other], "%s after own choices" % other)
			_choose(core, {"graphics_quality": "custom"})
			expect_eq(_parts(core), OWN, "\"oma\" after %s" % other)
		core.request_quit()
	return done()


## The window with its title bar and edges.
func _outer(core) -> Rect2i:
	return core.window_rect().grow_individual(FRAME["left"], FRAME["top"], FRAME["right"], FRAME["bottom"])


func t_windows():
	for c in [[Vector2i(1920, 1080), Rect2i(0, 0, 1920, 1032), 3], [Vector2i(1920, 1080), Rect2i(0, 48, 1920, 1032), 3], [Vector2i(1366, 768), Rect2i(0, 0, 1366, 720), 1],
			[Vector2i(2560, 1440), Rect2i(1920, 0, 2560, 1392), 4], [Vector2i(3840, 2160), Rect2i(0, 0, 3840, 2112), 5], [Vector2i(1024, 600), Rect2i(0, 0, 1024, 560), 1],
			[Vector2i(1296, 807), Rect2i(0, 0, 1296, 759), 2], [Vector2i(1296, 806), Rect2i(0, 0, 1296, 758), 1]]:
		_use(c[0], c[1])
		var core = _open(_env())
		if core == null:
			return done()
		var who := "work area %s" % c[1]
		var fit := WINDOW_SIZES.slice(0, c[2])
		expect_eq(core.set_setting("window_size", WINDOW_SIZES[0]), false, "%s: a window size is taken while full screen is on" % who)
		expect(core.set_setting("fullscreen", false), "%s: full screen off is refused" % who)
		expect_eq(core.graphics_options()["window_size"], fit, "%s: window sizes offered" % who)
		expect_eq(core.settings()["window_size"], fit[-1], "%s: the first window size" % who)
		for w in WINDOW_SIZES:
			expect_eq(core.set_setting("window_size", w), fit.has(w), "%s: whether %s is taken" % [who, w])
			if not fit.has(w):
				continue
			expect_eq(core.settings()["window_size"], w, "%s: the window size" % who)
			var inside: Rect2i = core.window_rect()
			var want := Vector2i(int(w.get_slice("x", 0)), int(w.get_slice("x", 1)))
			if c[0].x == 1024:      # not even the smallest fits
				expect(inside.size.x <= want.x and inside.size.y <= want.y and inside.size.x >= 800 and inside.size.y >= 450, "%s: the smaller window is %s" % [who, inside.size])
			else:
				expect_eq(inside.size, want, "%s: the size of the contents" % who)
			expect(c[1].encloses(_outer(core)), "%s: the window with its frame, %s, leaves the work area" % [who, _outer(core)])
		core.set_setting("fullscreen", true)
		expect_eq(core.window_rect(), Rect2i(), "%s: the window while full screen is on" % who)
		core.request_quit()
	return done()


func t_kept():
	var env := _env()
	var core = _open(env)
	if core == null:
		return done()
	_choose(core, OWN)
	_choose(core, {"graphics_quality": "high"})      # the own choices are kept beside the level
	_choose(core, {"fullscreen": false, "window_size": "1280x720"})
	core.close_settings()
	core.pause()
	core.pause_select("switch_player")
	new_game(core, "Jaan", "13+")
	run(core, 3.0)
	for start in ["another player", "a new start"]:
		if start == "a new start":
			core = restart(core, env)
		open_settings(core)
		var s: Dictionary = core.settings()
		expect_eq([s["graphics_quality"], s["fullscreen"], s["window_size"]], ["high", false, "1280x720"], "%s: level, full screen and window" % start)
		expect_eq(_parts(core), LEVEL_PARTS["high"], "%s: the parts" % start)
		_choose(core, {"graphics_quality": "custom"})
		expect_eq(_parts(core), OWN, "%s: \"oma\"" % start)
		_choose(core, {"graphics_quality": "high"})
		core.close_settings()
	for f in json_files(core.save_dir()):
		var player := read_text(core.save_dir() + "/" + f)
		for k in PARTS + ["window_size", "graphics_quality", "fullscreen"]:
			expect(not player.contains("\"%s\"" % k), "the player's file has \"%s\"" % k)
	var file: String = env["exe_dir"] + "/seaded.json"
	var data = JSON.parse_string(read_text(file))
	if expect(data is Dictionary, "seaded.json is no JSON object"):
		for k in PARTS + ["window_size", "graphics_quality", "fullscreen"]:
			expect(data.has(k), "seaded.json has no \"%s\"" % k)
	return done()


func _start_with(content: String):
	var env := _env()
	write_text(env["exe_dir"] + "/seaded.json", content)
	return _open(env)


func t_damaged():
	var usual := {"graphics_quality": "medium", "fullscreen": true, "window_size": "1600x900"}
	usual.merge(LEVEL_PARTS["medium"])
	for content in ["", "{", "[]", "null", "\"custom\"", "{\"graphics_quality\": {}}", "\u0001\u0002 ei ole seaded", "{\"resolution\": 75,, }"]:
		var core = _start_with(content)
		if core == null:
			return done()
		for k in usual:
			expect_eq(core.settings()[k], usual[k], "seaded.json is '%s': %s" % [content, k])
		core.request_quit()
	var good := {"graphics_quality": "custom", "fullscreen": false, "window_size": "1280x720", "volume_music": 30}
	good.merge(OWN)
	var bad := {"resolution": [77, 0, -50, 1e9, 75.5, "75", true, null, [75], {}], "shadows": ["täpsed", 0, null, true, ["off"]], "smoothing": [1, 8, -2, 2.5, "2", false, null],
		"grass": ["off", 1, null, {}], "window_size": ["800x600", "1280", 1280, [1280, 720], null, "2560x1440"], "fullscreen": [0, 1, "false", null],
		"graphics_quality": ["ultra", 2, null, [], ""]}
	for k in bad:
		for v in bad[k]:
			var file := good.duplicate()
			file[k] = v
			var core = _start_with(JSON.stringify(file))
			var s: Dictionary = core.settings()
			var want := good.duplicate()
			want[k] = usual[k]
			if k == "graphics_quality":
				want.merge(LEVEL_PARTS["medium"], true)
			for w in want:
				expect_eq(s[w], want[w], "seaded.json with %s = %s: %s" % [k, v, w])
			core.request_quit()
	var core = _start_with(JSON.stringify({"graphics_quality": "low", "fullscreen": false, "volume_music": 30, "volume_sfx": 40, "volume_voice": 50}))      # from an older version
	expect_eq([core.settings()["graphics_quality"], core.settings()["fullscreen"], core.settings()["volume_music"]], ["low", false, 30], "a seaded.json from before version 7")
	expect_eq(_parts(core), LEVEL_PARTS["low"], "a seaded.json from before version 7: the parts")
	return done()


func t_other_computer():
	_use(Vector2i(3840, 2160), Rect2i(), Vector2i(2560, 1440))
	var env := _env()
	var core = _open(env)
	if core == null:
		return done()
	_choose(core, {"fullscreen": false, "window_size": "2560x1440", "resolution": RESOLUTIONS[-1]})
	core.request_quit()
	for c in [[Vector2i(1366, 768), "1024x576"], [Vector2i(1920, 1080), "1600x900"]]:
		_use(c[0], Rect2i(), Vector2i(1024, 576))
		core = _open(env)
		expect_eq(core.settings()["window_size"], c[1], "the window on a screen of %s" % c[0])
		expect(_screen["usable"].encloses(_outer(core)), "the window leaves the screen of %s" % c[0])
		core.request_quit()
	# A picture of 150 % would be 5760 pixels wide on the full 4K screen.
	_use(Vector2i(3840, 2160), Rect2i(), Vector2i(1280, 720))
	core = _open(env)
	expect_eq(int(core.settings()["resolution"]), RESOLUTIONS[-1], "the resolution in a small window")
	core.set_setting("fullscreen", true)
	expect_eq(int(core.settings()["resolution"]), 100, "the resolution on the full 4K screen")
	return done()


func t_refused():
	_use(Vector2i(3840, 2160))
	var core = _open(_env())
	if core == null:
		return done()
	for c in [["resolution", 125], ["resolution", 77], ["resolution", "75"], ["shadows", "ultra"], ["smoothing", 8], ["grass", "off"], ["window_size", "800x600"], ["graphics_quality", "ultra"]]:
		var before: Dictionary = core.settings().duplicate(true)
		expect_eq(core.set_setting(c[0], c[1]), false, "%s = %s" % c)
		expect_eq(core.settings(), before, "the settings after %s = %s" % c)
	expect(core.open_graphics(), "the page does not open from the settings")
	expect_eq(core.screen(), "graphics", "the screen of the page")
	expect(core.set_setting("resolution", 75), "a choice on the page is refused")
	core.close_graphics()
	expect_eq(core.screen(), "settings", "the screen after the page")
	core.close_settings()
	expect_eq(core.open_graphics(), false, "the page opens without the parent's gate")
	expect_eq(core.set_setting("resolution", 50), false, "a choice without the parent's gate")
	expect_eq(int(core.settings()["resolution"]), 75, "the resolution afterwards")
	return done()
