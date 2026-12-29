extends SceneTree
# UX walk of iteration 14: trips by button from right against things (CODE-51), and walking right after brushing (CODE-50),
# on the delivered exe's data, with real mouse clicks and key events.
var out := ""
var project := ""
var s
const K := {"up": KEY_UP, "down": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT}
const DT := 1.0 / 30.0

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

func tick(n: int) -> void:
	for i in n:
		s.step(DT)
		await process_frame

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	img.save_png(out.path_join(name + ".png"))

func button(end: String) -> Button:
	for b in s.ui.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled and b.icon != null and b.icon.resource_path.get_basename().ends_with(end):
			return b
	return null

func click(b: Button) -> void:
	var at := b.get_global_rect().get_center()
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		root.push_input(e)

func put(p: Vector2, yaw: float) -> void:
	s.world.debug_place_player(p)
	s.world._face = yaw
	s.world._cut = true
	await tick(10)

func heading() -> float:
	var a: Vector3 = -s.world._camera.global_basis.z
	return rad_to_deg(atan2(-a.z, a.x))

func seen() -> bool:
	var cam: Camera3D = s.world._camera
	var p: Vector3 = s.world.player().global_position + Vector3(0, 1.0, 0)
	if cam.is_position_behind(p):
		return false
	return Rect2(Vector2.ZERO, root.get_visible_rect().size).has_point(cam.unproject_position(p))

func trip(label: String, from: Vector2, to: String, shots := "") -> void:
	await put(from, 90.0)
	var b := button("places/" + to)
	if b == null:
		print(label, ": no button for ", to, " loc=", s.core.location())
		return
	click(b)
	if s.core.travel_state().is_empty():
		print(label, ": click did not start a trip to ", to)
		return
	var W = s.world._walker
	var prev: Vector2 = s.world.walk_pos
	var through := 0
	var lost := 0
	var n := 0
	while n < 600 and not s.core.travel_state().is_empty():
		await tick(1)
		n += 1
		var p: Vector2 = s.world.walk_pos
		if p.distance_to(prev) < 2.0 and not W.clear(prev, p):
			through += 1
		if not seen():
			lost += 1
		prev = p
		if shots != "" and n in [1, 12, 24]:
			await shot("%s_%02d" % [shots, n])
	await tick(75)
	print("%s -> %s: trip %.1f s, frames through something %d, character out of picture %d, arrived %s, view heads %.0f, loc %s" % [label, to, n * DT, through, lost, s.world.walk_pos, heading(), s.core.location()])

func _run() -> void:
	s = load(project + "/src/tools/stage.gd").new(root)
	s.main.set_process_unhandled_input(true)
	s.player("5-6")
	await tick(40)
	var M = s.world.Map
	var W = s.world._walker
	# 1. press against a thing by holding a key (as a child does), then click a place
	for c in [["held_up_stable_back", Vector2(-18, -8), "down", "paddock"], ["held_left_paddock_west", Vector2(-10.5, -2), "right", "paddock"], ["held_barn", Vector2(-4.5, -18), "right", "arena"]]:
		await put(c[1], 90.0)
		# the view looks north, so screen right is east and screen down is south
		key(c[2], true)
		await tick(45)
		key(c[2], false)
		await tick(20)
		var at: Vector2 = s.world.walk_pos
		print(c[0], " pressed at ", at, " loc=", s.core.location())
		await shot(c[0])
		if button("places/" + c[3]) != null:
			await trip(c[0], at, c[3], c[0])
	# 2. trips from right against many things
	var all: Array = s.world.solids()
	var rng := RandomNumberGenerator.new()
	rng.seed = 14
	var k := 0
	for i in range(0, all.size(), 7):
		var r: Rect2 = all[i]
		var side: Vector2 = [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN][rng.randi() % 4]
		var p := r.get_center() + side * (absf((r.size / 2.0).dot(side)) + 0.501)
		if not W.can_stand(p):
			continue
		var places := ["stall", "paddock", "arena", "meadow"]
		places.erase(M.place_at(p))
		var to: String = places[rng.randi() % places.size()]
		s.world.debug_place_player(p)
		await tick(2)
		if button("places/" + to) != null:
			await trip("thing %d at %s" % [i, p], p, to)
			k += 1
		if k >= 30:
			break
	# 3. every standing place hugging anything: is the whole route clear?
	var tried := 0
	var bad := []
	for r: Rect2 in all:
		var g := r.grow(0.502)
		var pts := []
		var x := g.position.x
		while x <= g.end.x:
			pts.append(Vector2(x, g.position.y))
			pts.append(Vector2(x, g.end.y))
			x += 0.45
		var y := g.position.y
		while y <= g.end.y:
			pts.append(Vector2(g.position.x, y))
			pts.append(Vector2(g.end.x, y))
			y += 0.45
		pts.append(g.end)
		for p in pts:
			if not W.can_stand(p):
				continue
			tried += 1
			var to: String = ["stall", "paddock", "arena", "meadow"][tried % 4]
			var way: Array = s.world.route(p, to)
			for j in way.size() - 1:
				if not W.clear(way[j], way[j + 1]):
					bad.append([p, to])
					break
	print("routes from hugging places: ", tried, ", through something: ", bad.size(), " ", str(bad.slice(0, 15)))
	s.close()
	quit()
