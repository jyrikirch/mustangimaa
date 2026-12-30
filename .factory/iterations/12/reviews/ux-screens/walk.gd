extends SceneTree
# UX walk of iteration 12: the turning view and the distance of the chewing, with real key events, on the delivered exe's data.
var out := ""
var project := ""
var s
const K := {"up": KEY_UP, "down": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT}
const DT := 1.0 / 30.0
var off := 0
var run_off := 0
var worst_off := 0
var total := 0

func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0]
	project = OS.get_cmdline_user_args()[1]
	_run.call_deferred()

func key(n: String, on: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = K[n]
	e.physical_keycode = K[n]
	e.pressed = on
	Input.parse_input_event(e)
	Input.flush_buffered_events()

# is the character's chest inside the picture
func seen() -> bool:
	var cam: Camera3D = s.world._camera
	var p: Vector3 = s.world.player().global_position + Vector3(0, 1.0, 0)
	if cam.is_position_behind(p):
		return false
	return Rect2(Vector2.ZERO, root.get_visible_rect().size).has_point(cam.unproject_position(p))

func tick(n: int) -> void:
	for i in n:
		s.step(DT)
		await process_frame
		if s.world.player().visible:
			total += 1
			if not seen():
				off += 1
				run_off += 1
				worst_off = maxi(worst_off, run_off)
			else:
				run_off = 0

func chew() -> int:
	var p = s.main._sounds._loops.get("amb_stall")
	return 0 if p == null else roundi(100.0 * db_to_linear(p.volume_db))

func info(label: String) -> void:
	var p: Vector3 = s.world.player().global_position
	var cam: Camera3D = s.world._camera
	print("%s | at=(%.1f,%.1f) view=%.0f loc=%s chew=%d%% dist=%.1f camdist=%.1f tilt=%.0f chest_px=%s" % [label, p.x, p.z, s.world._turn.yaw, s.core.location(), chew(), s.world.boxed_horse_distance(), cam.global_position.distance_to(p), cam.rotation_degrees.x, str(Vector2i(cam.unproject_position(p + Vector3(0, 1, 0))))])

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	img.save_png(out.path_join(name + ".png"))
	info(name)

func hold(k: String, sec: float, name := "", every := 0.0) -> void:
	key(k, true)
	var n := int(sec / DT)
	for i in n:
		await tick(1)
		if every > 0.0 and (i + 1) % int(every / DT) == 0:
			await shot("%s_%d" % [name, (i + 1) / int(every / DT)])
	key(k, false)
	await tick(int(0.7 / DT))
	if every == 0.0 and name != "":
		await shot(name)

func _run() -> void:
	s = load(project + "/src/tools/stage.gd").new(root)
	s.main.set_process_unhandled_input(true)
	s.player("5-6")
	await tick(60)
	await shot("a_start")
	await hold("down", 3.0, "b_down", 0.75)
	await hold("left", 3.0, "c_left", 1.0)
	await hold("right", 0.3, "d_tap_right")
	await hold("right", 0.3)
	await hold("right", 0.3, "d_tap_right3")
	var before: Vector3 = s.world.player().global_position
	for i in 12:
		await hold(["left", "right", "down", "up"][i % 4], 0.2)
	print("mash moved ", before.distance_to(s.world.player().global_position))
	await shot("e_mashed")
	await hold("up", 6.0, "f_up6")
	await hold("right", 4.0, "g_right4")
	for spot in [Vector2(1.0, -10.0), Vector2(-6.4, -19.0), Vector2(13.5, -14.0)]:
		s.world.debug_place_player(spot)
		s.world._turn.cut(90.0)
		await tick(30)
		await hold("up", 2.0)
		info("wall_facing %s" % spot)
		off = 0
		total = 0
		worst_off = 0
		await hold("down", 0.15)
		await hold("left", 1.5, "h_wall_%d" % int(spot.x), 0.5)
		print("  off screen frames %d/%d, longest %.1f s" % [off, total, worst_off * DT])
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	s.world.debug_place_player(Vector2(-18, 8))
	s.world._turn.cut(90.0)
	await tick(30)
	off = 0
	total = 0
	worst_off = 0
	for i in 150:
		await hold(["left", "right", "down", "up", "up"][rng.randi() % 5], rng.randf_range(0.3, 2.5))
		if s.core.screen() != "farm":
			info("left farm: " + s.core.screen())
			await shot("i_screen_%d" % i)
			break
	print("random: off %d/%d longest %.1f s" % [off, total, worst_off * DT])
	await shot("j_after_random")
	for d in [2.0, 5.0, 10.0, 15.0, 19.0, 25.0]:
		s.world.debug_place_player(Vector2(-19.41, -0.35 + d))
		await tick(90)
		info("chew %.0f m" % d)
	s.close()
	quit()
