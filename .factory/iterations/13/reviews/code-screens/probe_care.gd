extends SceneTree
# Code review probe (iteration 13): the view in the first step after grooming, and what the character can still reach.
# Run: godot --headless --path . -s <absolute path of this file>

var _done := false


func _process(_d: float) -> bool:
	if _done:
		return true
	_done = true
	var H = load("res://tests/unit/scene_helpers.gd")
	var World = load("res://src/game/world.gd")
	var c = H.core_with_profile("probe")
	var w: Node3D = World.new()
	root.add_child(w)
	for dir in [Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0)]:
		for i in 300:
			w.show_state(c, 1.0 / 60.0)
		w.on_event({"type": "horse_reaction", "horse_id": c.selected_horse(), "cause": "groom"})
		for i in 30:
			w.show_state(c, 1.0 / 60.0)
		var facing: float = w._face
		w.walk(c, dir, 1.0 / 60.0)
		w.show_state(c, 1.0 / 60.0)
		var a: Vector3 = -w.camera().global_basis.z
		print("walk %s: stood facing %.0f, view in the first frame after care heads %.0f" % [
			dir, facing, rad_to_deg(atan2(-a.z, a.x))])
		w.debug_place_player(World.Map.SPOT["stall"])
		w._face = 90.0
		w._cut = true
	var M = World.Map
	print("GROOM_PLAYER blocked: ", w.blocked(M.GROOM_PLAYER))
	for k in M.SPOT:
		print("spot %s blocked: %s, way from yard: %d corners" % [k, w.blocked(M.SPOT[k]), w._walker.way(Vector2(-10, 12), M.SPOT[k]).size()])
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var tried := 0
	var lost := 0
	while tried < 1500:
		var p := Vector2(rng.randf_range(M.BOUNDS.position.x, M.BOUNDS.end.x), rng.randf_range(M.BOUNDS.position.y, M.BOUNDS.end.y))
		if not w._walker.can_stand(p):
			continue
		tried += 1
		if w._walker.way(Vector2(-10, 12), p).is_empty():
			lost += 1
	print("places without a way from the yard: %d of %d" % [lost, tried])
	root.remove_child(w)
	w.free()
	quit(0)
	return true
