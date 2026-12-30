extends "walk.gd"
# The two places where walk2.gd lost the character: stand there for 5 s. Then count such places on open ground.

func _run() -> void:
	s = load(project + "/src/tools/stage.gd").new(root)
	s.main.set_process_unhandled_input(true)
	s.player("5-6")
	await tick(60)
	var spots := [[Vector2(-2.8, 28.6), -173.0, "l_stand_field"], [Vector2(-62.3, 15.6), -43.0, "l_stand_west"]]
	for c in spots:
		s.world.debug_place_player(c[0])
		s.world._turn.cut(c[1])
		await tick(150)
		await shot(c[2])
		print("  chest seen after 5 s standing: ", seen())
		# one step forward and back: does it come back
		await hold("up", 0.6, c[2] + "_step")
		print("  chest seen after a step: ", seen())
	# how common: walkable places all over the farm, eight view directions, standing
	var tried := 0
	var lost := 0
	var x := -66.0
	while x < 80.0:
		var z := -120.0
		while z < 32.0:
			var p := Vector2(x, z)
			if s.world._walker.can_stand(p):
				for yaw in [90.0, 45.0, 0.0, -45.0, -90.0, -135.0, 180.0, 135.0]:
					s.world.debug_place_player(p)
					s.world._turn.cut(yaw)
					s.world._camera._target = Vector3.INF
					for i in 3:
						s.step(DT)
					tried += 1
					if not seen():
						lost += 1
			z += 3.1
		x += 3.1
	print("standing places: character not in the picture in %d of %d (%.1f %%)" % [lost, tried, 100.0 * lost / maxi(tried, 1)])
	s.close()
	quit()
