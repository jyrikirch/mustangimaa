extends "walk.gd"
# The one trip with a frame whose straight line crossed something: where, and is the character ever inside it?

func _run() -> void:
	s = load(project + "/src/tools/stage.gd").new(root)
	s.main.set_process_unhandled_input(true)
	s.player("5-6")
	await tick(40)
	var W = s.world._walker
	await put(Vector2(-55.9092, -33.19695), 90.0)
	print("loc ", s.core.location(), " route ", s.world.route(s.world.walk_pos, "paddock"))
	var b := button("places/paddock")
	if b == null:
		s.core.travel_to("paddock")
	else:
		click(b)
	var prev: Vector2 = s.world.walk_pos
	while not s.core.travel_state().is_empty():
		await tick(1)
		var p: Vector2 = s.world.walk_pos
		if p.distance_to(prev) < 2.0 and not W.clear(prev, p):
			print("chord ", prev, " -> ", p, " length ", prev.distance_to(p), " ends inside: ", W.blocked(prev), " ", W.blocked(p))
		prev = p
	s.close()
	quit()
