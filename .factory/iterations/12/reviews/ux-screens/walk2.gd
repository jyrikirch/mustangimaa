extends "walk.gd"
# Where is the character out of the picture for more than a second, and does that last when it stands?
var shots := 0

func _run() -> void:
	s = load(project + "/src/tools/stage.gd").new(root)
	s.main.set_process_unhandled_input(true)
	s.player("5-6")
	await tick(60)
	for seed_ in [5, 11]:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_
		s.world.debug_place_player(Vector2(-18, 8))
		s.world._turn.cut(90.0)
		await tick(30)
		for i in 120:
			var k: String = ["left", "right", "down", "up", "up"][rng.randi() % 5]
			var sec := rng.randf_range(0.3, 2.5)
			key(k, true)
			var run := 0
			var longest := 0
			for f in int(sec / DT) + 21:
				if f == int(sec / DT):
					key(k, false)
				await tick(1)
				run = 0 if seen() else run + 1
				longest = maxi(longest, run)
				if run == 30 and shots < 6:
					shots += 1
					await shot("k_lost_%d" % shots)
			if longest * DT >= 1.0 or run > 0:
				info("seed %d step %d key %s %.1fs: lost %.1f s, still lost after stop=%s" % [seed_, i, k, sec, longest * DT, str(run > 0)])
			if s.core.screen() != "farm":
				break
	s.close()
	quit()
