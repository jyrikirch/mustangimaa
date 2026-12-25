extends "res://tests/acceptance/game/suite.gd"
## FR-021 AC-2 and AC-3 with real processes (game/closing.gd): the game is closed like a player does it, or killed while it
## saves. Seconds here are only a guard against a process that hangs.

const HELPER := "res://tests/acceptance/game/closing.gd"
const GUARD := 120.0


func define() -> void:
	test("FR-021 / AC-2 and FR-029 / AC-2: closing the window and clicking Välju each end the game by itself, with the profile saved", "t_closed")
	test("FR-021 / AC-3: a game killed in the middle of saving leaves a whole old or new profile, six times in a row", "t_killed")


func _start(way: String, env: Dictionary) -> int:
	return OS.create_process(OS.get_executable_path(), PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"),
		"-s", HELPER, "--", "--way=" + way, "--dir=" + env["exe_dir"].get_base_dir()]))


## Waits for something; kills the process and returns false when it does not come.
func _wait(pid: int, ready: Callable) -> bool:
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < GUARD * 1000.0:
		if ready.call():
			return true
		OS.delay_msec(5)
	OS.kill(pid)
	return false


## Windows needs a moment to let go of the files of a killed process. No player starts the game again that fast.
func _released(folder: String) -> void:
	OS.delay_msec(500)
	for i in 100:
		if files_in(folder).all(func(f): return FileAccess.open(folder + "/" + f, FileAccess.READ_WRITE) != null):
			return
		OS.delay_msec(100)


func t_closed():
	for way in ["window", "menu"]:
		var env := new_env(way)
		var pid := _start(way, env)
		if not expect(pid > 0, "the game does not start"):
			return done()
		if not expect(_wait(pid, func(): return not OS.is_process_running(pid)), "%s: the game does not end" % way):
			continue
		expect_eq(OS.get_process_exit_code(pid), 0, "%s: exit code" % way)
		var core = boot(env)
		var list: Array = core.start_screen()["profiles"]
		if expect(list.size() == 1 and list[0]["readable"], "%s: the player is not saved" % way) and core.select_profile(list[0]["id"]):
			var want := {"food": 33.0, "water": 44.0, "energy": 55.0, "clean": 66.0, "mood": 77.0}
			for b in want:
				expect_near(core.bars().get(b), want[b], 1.0, "%s: the bar %s after closing" % [way, b])
	return done()


func t_killed():
	for i in 6:
		var env := new_env("kill")
		var mark: String = env["exe_dir"].get_base_dir() + "/saving"
		var pid := _start("save", env)
		if not expect(pid > 0 and _wait(pid, func(): return FileAccess.file_exists(mark)), "the game does not begin to save"):
			return done()
		OS.delay_msec(20 + 37 * i)
		expect(OS.is_process_running(pid), "the saving ended by itself")
		OS.kill(pid)
		_released(env["exe_dir"] + "/save")
		var core = boot(env)
		var list: Array = core.start_screen()["profiles"]
		if not expect(list.size() == 1 and list[0]["readable"] and core.select_profile(list[0]["id"]), "kill %d: the player cannot be opened: %s" % [i + 1, list]):
			continue
		expect_eq(core.profile()["name"], "Mari", "kill %d: name" % (i + 1))
		var values: Array = core.bars().values()
		expect(values.max() - values.min() < 0.01, "kill %d: the profile is a mixture of two savings: %s" % [i + 1, core.bars()])
	return done()
