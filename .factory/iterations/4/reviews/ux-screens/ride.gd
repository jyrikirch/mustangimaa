extends SceneTree
var main
var out := ""
var n := 0
const Main = preload("res://src/game/main.tscn")

func L(s) -> void:
	print("UXLOG ", s)

func wait(sec: float) -> void:
	await create_timer(sec).timeout

func focus() -> String:
	var f = root.gui_get_focus_owner()
	if f == null: return "none"
	return "%s '%s' fid=%s" % [f.get_class(), (f.text if "text" in f else ""), str(f.get_meta("fid", ""))]

func shot(name: String) -> void:
	await process_frame
	await process_frame
	n += 1
	root.get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [out, n, name])
	var c = main.core
	L("[%s] screen=%s loc=%s speaking=%s focus=%s pos=%s" % [name, c.screen(), c.location(), str(c.speaking()), focus(), str(main.world.walk_pos)])

func key(code, pressed := true) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)

func tap(code) -> void:
	key(code, true)
	await wait(0.08)
	key(code, false)

func hold(code, sec: float) -> void:
	key(code, true)
	await wait(sec)
	key(code, false)
	await wait(0.1)

func fresh() -> void:
	if main:
		main.queue_free()
		await process_frame
	main = Main.instantiate()
	root.add_child(main)
	await wait(0.5)

func mk(name, gender, face, age, case_ := "lower") -> void:
	var c = main.core
	c.begin_new_profile()
	var r = c.create_profile({"name": name, "gender": gender, "face": face, "age_group": age, "letter_case": case_})
	L("create %s -> %s" % [name, str(r)])

func all_btns(n_: Node, acc: Array) -> Array:
	for ch in n_.get_children():
		if ch is BaseButton and ch.is_visible_in_tree():
			acc.append(ch)
		all_btns(ch, acc)
	return acc

func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	_run.call_deferred()

func ride_group(name, gender, face, age, manual) -> void:
	var c = main.core
	mk(name, gender, face, age)
	for h in c.horses(): c.name_horse(h["id"], "Tuisk" if h["type"]=="horse" else "Täpi")
	await wait(0.5)
	c.lead_horse_to("paddock")
	await wait(5.0)
	c.lead_horse_to("arena")
	await wait(0.6)
	for i in range(8):
		c.answer_choice(i)
		if c.screen() != "gate": break
	await wait(0.8)
	L("%s mount=%s screen=%s" % [age, str(c.mount()), c.screen()])
	await wait(1.0)
	c.start_course("pony")
	await wait(0.6)
	await shot("ride_start_" + age)
	if manual:
		await tap(KEY_UP)
		await wait(0.2)
		await tap(KEY_UP)
		await wait(0.2)
	var pauses := 0
	var taps := 0
	var t0 := Time.get_ticks_msec()
	var k := 0
	while Time.get_ticks_msec() - t0 < 100000:
		var rs = c.ride_state()
		if not rs["on_course"]:
			break
		if rs["takeoff_in"] < 0.12 and rs["takeoff_in"] > -1.0:
			taps += 1
			await tap(KEY_SPACE)
			await wait(0.1)
			if c.screen() != "ride":
				pauses += 1
				L("SCREEN CHANGED to %s after Space" % c.screen())
				await shot("paused_by_space")
				if c.screen() == "pause": c.pause_select("continue")
		await wait(0.05)
		k += 1
		if k % 200 == 0:
			await shot("riding_%s_%d" % [age, k])
			L("rs=%s" % str(rs))
	L("%s ride taps=%d pauses=%d faults=%s last=%s" % [age, taps, pauses, str(c.ride_state()["faults"]), str(c.last_ride_result())])
	await shot("result_early_" + age)
	await tap(KEY_SPACE)
	await wait(0.3)
	L("space right after ride: screen=%s focus=%s" % [c.screen(), focus()])
	await wait(1.2)
	await shot("result_focus_" + age)
	L("result focus after 1.5s=%s" % focus())
	await tap(KEY_ESCAPE)
	await wait(0.4)
	L("Esc on result: screen=%s focus=%s" % [c.screen(), focus()])
	await shot("pause_" + age)
	if c.screen() == "pause":
		c.pause_select("switch_player")
	await wait(0.3)

func _run() -> void:
	await fresh()
	root.size = Vector2i(1280, 720)
	await ride_group("Mari", "girl", "face1", "3-4", false)
	await ride_group("Karl", "boy", "face2", "7-9", true)
	L("DONE")
	quit()
