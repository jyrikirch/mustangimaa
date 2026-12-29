extends SceneTree
# Code review probe (iteration 13): a trip by button from a place where the character was walked against something.
# Counts the routes that go through something solid on their way.

var _done := false


func _process(_d: float) -> bool:
	if _done:
		return true
	_done = true
	var H = load("res://tests/unit/scene_helpers.gd")
	var World = load("res://src/game/world.gd")
	var c = H.core_with_profile("way")
	var w: Node3D = World.new()
	root.add_child(w)
	var M = World.Map
	var tried := 0
	var through := 0
	var examples := 0
	var solids: Array = w.solids()
	for i in solids.size():
		if i % 3 != 0:
			continue
		var r: Rect2 = solids[i]
		for side in [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]:
			var p: Vector2 = r.get_center() + side * (absf((r.size / 2.0).dot(side)) + 0.52)
			if not w._walker.can_stand(p):
				continue
			tried += 1
			var pts: Array = w.route(p, "stall")
			for k in pts.size() - 1:
				if not w._walker.clear(pts[k], pts[k + 1]):
					through += 1
					if examples < 4:
						examples += 1
						print("through something: from %s, stretch %s -> %s" % [p, pts[k], pts[k + 1]])
					break
	print("routes to the stable through something: %d of %d standing places pressed against a thing" % [through, tried])
	root.remove_child(w)
	w.free()
	quit(0)
	return true
