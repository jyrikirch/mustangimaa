extends "walk.gd"
# Walking into a conifer with low branches (the wide tree stops of this round): where does the character stop, and what is seen.

func _run() -> void:
	s = load(project + "/src/tools/stage.gd").new(root)
	s.main.set_process_unhandled_input(true)
	s.player("5-6")
	await tick(40)
	var M = s.world.Map
	var wide := []
	for r in s.world._plants.solids:
		if r.size.x > 1.2:
			wide.append(r)
	print("wide tree stops: %d, half widths %.2f to %.2f" % [wide.size(), wide.map(func(r): return r.size.x / 2.0).min(), wide.map(func(r): return r.size.x / 2.0).max()])
	var n := 0
	for r in wide:
		var start: Vector2 = r.get_center() + Vector2(0, r.size.y / 2.0 + 3.0)
		if n < 2 and s.world._walker.can_stand(start):
			n += 1
			await put(start, M.yaw_of(Vector2.UP))
			key("up", true)
			await tick(36)
			await shot("i_conifer%d" % n)
			key("up", false)
			await tick(30)
			var p: Vector3 = s.world.player().global_position
			print("stopped %.2f m from the middle of the trunk" % Vector2(p.x, p.z).distance_to(r.get_center()))
	s.close()
	quit()
