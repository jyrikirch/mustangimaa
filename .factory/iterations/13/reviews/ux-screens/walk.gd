extends SceneTree
# UX walk of iteration 13: the view with the back against something, on the delivered exe's data, with real key events.
var out := ""
var project := ""
var s
const K := {"up": KEY_UP, "down": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT}
const DT := 1.0 / 30.0
var count := {}
var run := {}
var worst := {}
var total := 0
var prev := Vector3.INF
var jumps := 0
var maxdown := 0.0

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

func panels() -> Array:
	var list := []
	for n in s.ui.find_children("*", "PanelContainer", true, false):
		if n.is_visible_in_tree():
			list.append(n.get_global_rect())
	return list

# "" seen, "out" outside the picture, "panel" behind a menu panel
func where(h: float) -> String:
	var cam: Camera3D = s.world._camera
	var p: Vector3 = s.world.player().global_position + Vector3(0, h, 0)
	if cam.is_position_behind(p):
		return "out"
	var q := cam.unproject_position(p)
	if not Rect2(Vector2.ZERO, root.get_visible_rect().size).has_point(q):
		return "out"
	for r in panels():
		if r.has_point(q):
			return "panel"
	return ""

func tally(k: String, on: bool) -> void:
	run[k] = run.get(k, 0) + 1 if on else 0
	if on:
		count[k] = count.get(k, 0) + 1
	worst[k] = maxi(worst.get(k, 0), run[k])

func tick(n: int) -> void:
	for i in n:
		s.step(DT)
		await process_frame
		if s.world.player().visible:
			total += 1
			for h in [["chest", 1.0], ["head", 1.3]]:
				var w := where(h[1])
				tally(h[0] + "_out", w == "out")
				tally(h[0] + "_panel", w == "panel")
			var c: Vector3 = s.world._camera.global_position
			if prev != Vector3.INF and c.distance_to(prev) > 1.5:
				jumps += 1
			prev = c
			maxdown = maxf(maxdown, -s.world._camera.rotation_degrees.x)

func reset() -> void:
	count = {}
	run = {}
	worst = {}
	total = 0
	jumps = 0
	maxdown = 0.0
	prev = Vector3.INF

func report(label: String) -> void:
	var t := "%s: %d frames, jumps>1.5m %d, max down %.0f" % [label, total, jumps, maxdown]
	for k in count:
		t += " | %s %d (longest %.2f s)" % [k, count[k], worst[k] * DT]
	print(t)

func info(label: String) -> void:
	var p: Vector3 = s.world.player().global_position
	var cam: Camera3D = s.world._camera
	print("%s | at=(%.1f,%.1f) loc=%s camdist=%.2f tilt=%.0f fov=%.0f chest=%s head=%s head_px=%s" % [label, p.x, p.z, s.core.location(), cam.global_position.distance_to(p), cam.rotation_degrees.x, cam.fov, where(1.0), where(1.3), str(Vector2i(cam.unproject_position(p + Vector3(0, 1.3, 0))))])

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	img.save_png(out.path_join(name + ".png"))
	info(name)

func put(p: Vector2, yaw: float) -> void:
	s.world.debug_place_player(p)
	s.world._face = yaw
	s.world._cut = true
	await tick(20)

func press(k: String, sec: float) -> void:
	key(k, true)
	await tick(int(sec / DT))
	key(k, false)
	await tick(int(0.7 / DT))

func _run() -> void:
	s = load(project + "/src/tools/stage.gd").new(root)
	s.main.set_process_unhandled_input(true)
	s.player("5-6")
	await tick(60)
	await shot("a_start")
	print("panels ", panels())
	var spots := [["b_tree", Vector2(-2.8, 28.6), -173.0], ["c_south_fence", Vector2(-61.8, 33.1), 85.6], ["d_west", Vector2(-62.3, 15.6), -43.0]]
	var M = s.world.Map
	# back to the barn, the silo, the well, the stable's back wall
	for k in [0, 1, 2, 4]:
		var things: Array = s.world.scenery("building") + s.world.scenery("water")
		if k >= things.size():
			continue
		var r: Rect2 = s.world.solids()[k]
		var side := Vector2.DOWN if k != 0 else Vector2.UP
		spots.append(["e_wall%d" % k, r.get_center() + side * (r.size.y / 2.0 + 0.51), M.yaw_of(side)])
	for c in spots:
		if not s.world._walker.can_stand(c[1]):
			print("cannot stand ", c)
			continue
		await put(c[1], c[2])
		await shot(c[0])
		reset()
		await press("left", 0.5)
		await shot(c[0] + "_left")
		report(c[0] + " step left")
		# back again, then "down": walk towards the viewer, which is where the thing is
		await put(c[1], c[2])
		reset()
		var before: Vector3 = s.world.player().global_position
		key("down", true)
		await tick(30)
		await shot(c[0] + "_down")
		key("down", false)
		await tick(20)
		report(c[0] + " down, moved %.2f" % before.distance_to(s.world.player().global_position))
	# in front of the horses in the stable
	for i in M.STALLS.size():
		s.world.debug_place_player(Vector2(-18, -5))
	for seed_ in [5, 11, 23]:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_
		await put(Vector2(-18, 8), 90.0)
		reset()
		for i in 150:
			await press(["left", "right", "down", "up", "up"][rng.randi() % 5], rng.randf_range(0.3, 2.5))
			if s.core.screen() != "farm":
				info("left farm: " + s.core.screen())
				break
		report("random seed %d" % seed_)
	# walk into the things of the farm and stop: what is seen
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 99
	var shots := 0
	var all: Array = s.world.solids()
	reset()
	var tried := 0
	var hidden := 0
	for i in range(0, all.size(), 3):
		var r: Rect2 = all[i]
		var side: Vector2 = [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN][rng2.randi() % 4]
		var p := r.get_center() + side * (absf((r.size / 2.0).dot(side)) + 0.51)
		if not s.world._walker.can_stand(p):
			continue
		await put(p, M.yaw_of(side))
		tried += 1
		if where(1.3) != "" or where(1.0) != "":
			hidden += 1
			if shots < 4:
				shots += 1
				await shot("f_hidden_%d" % shots)
	print("back to things: hidden %d of %d" % [hidden, tried])
	# pockets: every place where one can stand must be reachable from the start (horses not counted)
	var W = s.world._walker
	var cell := 0.25
	var seen := {}
	var start := Vector2i(Vector2(-18, 8) / cell)
	var q: Array[Vector2i] = [start]
	seen[start] = true
	var i2 := 0
	while i2 < q.size():
		var a := q[i2]
		i2 += 1
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var b: Vector2i = a + d
			var p := Vector2(b) * cell
			if seen.has(b) or p.x < -90 or p.x > 110 or p.y < -150 or p.y > 50 or not W.can_stand(p):
				continue
			seen[b] = true
			q.append(b)
	var x := -90.0
	var lost := []
	while x <= 110.0:
		var z := -150.0
		while z <= 50.0:
			if W.can_stand(Vector2(x, z)) and not seen.has(Vector2i(Vector2(x, z) / cell)):
				lost.append(Vector2(x, z))
			z += 0.5
		x += 0.5
	print("reached cells %d, standable but unreachable %d e.g. %s" % [seen.size(), lost.size(), str(lost.slice(0, 12))])
	s.close()
	quit()
