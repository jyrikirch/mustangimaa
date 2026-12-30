extends "walk.gd"
# Walking right after brushing with real clicks, mouse moves and arrow keys.

func motion(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	e.relative = Vector2(40, 0)
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(e)

func _run() -> void:
	s = load(project + "/src/tools/stage.gd").new(root)
	s.main.set_process_unhandled_input(true)
	s.player("5-6")
	await tick(40)
	for dir in ["up", "right", "down", "left"]:
		for wait in [3, 60]:
			s.core.lead_horse_to("stall")
			await put(Vector2(-18, 8), 90.0)
			var b: Button = null
			for n in s.ui.find_children("*", "Button", true, false):
				if n.is_visible_in_tree() and str(n.get_meta("fid", "")).begins_with("care.brush"):
					b = n
			if b == null:
				print("no brush button")
				break
			click(b)
			await tick(5)
			var strokes := 0
			while s.core.care_action() != "" and strokes < 200:
				s.core.care_stroke(true)
				strokes += 1
			for e in s.core.drain_events():
				s.world.on_event(e)
			await tick(wait)
			var before := heading()
			var start: Vector2 = s.world.walk_pos
			if dir == "right" and wait == 3:
				await shot("care_before")
			key(dir, true)
			var h := []
			var prev := before
			var biggest := 0.0
			var lost := 0
			for i in 90:
				await tick(1)
				var now := heading()
				if i == 0:
					h.append(now)
				else:
					biggest = maxf(biggest, absf(wrapf(now - prev, -180, 180)))
				prev = now
				if not seen():
					lost += 1
				if dir == "right" and wait == 3 and i in [0, 20]:
					await shot("care_right_%02d" % i)
				if i == 8:
					var m: Vector2 = s.world.walk_pos - start
					h.append(s.world.Map.yaw_of(m))
			key(dir, false)
			await tick(30)
			print("%s after %.1f s: care view heads %.0f, first walking picture %.0f, walks %.0f, biggest turn per frame %.1f deg (limit 4 at 30 fps), end view %.0f, out of picture %d" % [dir, wait * DT, before, h[0], h[1], biggest, heading(), lost])
	s.close()
	quit()
