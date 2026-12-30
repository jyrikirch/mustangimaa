extends "res://tests/acceptance/game/suites/test_fr032_world.gd"
## FR-032 AC-7 with the turning view of requirements version 6. t_ac7 in test_fr032_world.gd walks with world.walk(); here the
## character walks by keys, so the view swings round: in all four places with the horse beside it, and away from everything solid
## there, where the camera would come to stand in the thing behind the character.

const KEYS := {"up": KEY_UP, "right": KEY_RIGHT, "down": KEY_DOWN, "left": KEY_LEFT}
const NEAR := 12.0            # m around the spot where a trip ends: what belongs to the place

var _solids := []


func define() -> void:
	test("FR-032 / AC-7: the camera is never inside a model or under the ground while the view turns, in all four places", "t_places")
	test("FR-032 / AC-7: the camera is never inside a model or under the ground when the character walks away from a wall, a tree or a fence of a place", "t_from_walls")


## The next test finds the character in the stall, also when this one failed.
func end_test() -> Array:
	if is_instance_valid(main) and core != null:
		for way in KEYS:
			_press(way, false)
		if core.screen() == "farm" and not core.rider_state()["mounted"]:
			for to in ["paddock", "stall"]:
				core.travel_to(to)
				for i in 60:
					tick(0.1)
	return super()


func _press(way: String, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = KEYS[way]
	e.physical_keycode = e.keycode
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


## The same limits as in t_ac7.
func _find_solids() -> void:
	_solids = []
	for kind in ["building", "tree_birch", "tree_broadleaf", "tree_conifer", "fence", "bush", "rock"]:
		for t in things(kind):
			var b := thing_box(t)
			if kind == "building":
				b = AABB(b.position + Vector3(EAVES, 0, EAVES), b.size - Vector3(2.0 * EAVES, 0.5, 2.0 * EAVES))
			elif kind.begins_with("tree"):
				b = AABB(b.position + b.size * 0.15, b.size * 0.7)
			if b.size.x > 0.0 and b.size.z > 0.0:
				_solids.append([kind, b, t if (kind.begins_with("tree") or kind == "bush") and t["node"] is MultiMeshInstance3D else null])


func _clear(where: String) -> bool:
	var c: Vector3 = world.camera().global_position
	var who := flat(world.player().global_position)
	if not expect(c.y > ground_under(c) + 0.2, "%s: the camera is under or in the ground at %s" % [where, c]):
		return false
	if not expect(flat(c).distance_to(who) > 0.25 or c.y > ground_under(c) + 1.55, "%s: the camera is inside the character at %s" % [where, c]):
		return false
	for s in _solids:
		if s[1].has_point(c) and (s[2] == null or _touches(s[2], c)):
			return expect(false, "%s: the camera is inside a %s at %s, the character is at %s" % [where, s[0], c, who])
	for h in core.horses():
		var node: Node3D = world.horse_node(h["id"])
		if node.global_position.distance_to(c) > 3.0:
			continue
		var b := horse_body(h["id"])
		for bone in BARREL.slice(0, 4) + NECK + ["Head"]:
			if not expect(b.bone(bone).distance_to(c) > 0.3, "%s: the camera is inside a horse at %s" % [where, c]):
				return false
	return true


## Holds a key; ends with false when the camera is somewhere it must not be.
func _walk_by_key(way: String, seconds: float, where: String) -> bool:
	_press(way, true)
	var ok := true
	for i in roundi(seconds / 0.05):
		tick(0.05)
		if not _clear(where):
			ok = false
			break
	_press(way, false)
	tick(0.05)
	return ok


func _direction() -> Vector2:
	return flat(-world.camera().global_basis.z).normalized()


func t_places():
	if not await _ready_world() or not offers(["horse_node"]):
		return done()
	_find_solids()
	for place in PLACES:
		if not await with_horse_at(place):
			return done()
		await steps(2.2, 0.1)
		var spot := flat(world.player().global_position)
		var began := _direction()
		var most := 0.0
		for way in ["right", "down", "left", "up", "right", "right", "down", "down", "left", "left", "down"]:
			if not await _walk_by_key(way, 1.6, "%s, %s held" % [place, way]):
				return done()
			most = maxf(most, absf(rad_to_deg(began.angle_to(_direction()))))
			if flat(world.player().global_position).distance_to(spot) > 14.0:
				world.debug_place_player(spot)
		expect(most > 60.0, "%s: the view turned only by %.0f°, so the turning view was not tried" % [place, most])
		core.travel_to("paddock" if place != "paddock" else "stall")      # back to the horse for the next place
		_until_location("paddock" if place != "paddock" else "stall")
	return done()


func t_from_walls():
	if not await _ready_world() or not offers(["horse_node"]):
		return done()
	_find_solids()
	var tried := {}
	var turned := 0
	for place in PLACES:
		core.travel_to(place)
		_until_location(place)
		await steps(2.2, 0.1)
		var spot := flat(world.player().global_position)
		for kind in ["building", "tree_birch", "tree_broadleaf", "tree_conifer", "bush", "rock", "fence"]:
			for t in things(kind):
				var box := footprint(thing_box(t))
				if spot.distance_to(spot.clamp(box.position, box.end)) > NEAR:
					continue
				for side in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
					var from := _beside_thing(box, side)
					if from == Vector2.INF or from.distance_to(spot) > NEAR + 3.0:
						continue
					tried[kind] = tried.get(kind, 0) + 1
					# Whatever way the view looks now: the key that leads away from the thing.
					var best := "up"
					for way in KEYS:
						if _on_screen(way).dot(side) > _on_screen(best).dot(side):
							best = way
					var view := _direction()
					if not await _walk_by_key(best, 1.5, "%s, walking away from a %s" % [place, kind]):
						return done()
					turned += int(absf(rad_to_deg(view.angle_to(_direction()))) > 60.0)
	expect(tried.get("building", 0) >= 2 and tried.get("fence", 0) >= 10 and tried.values().reduce(func(a, b): return a + b, 0) >= 30, "too few walks: %s" % [tried])
	expect(turned >= 10, "the view turned in only %d walks, so the turning view was not tried" % turned)
	return done()


func _on_screen(way: String) -> Vector2:
	return _direction().rotated(deg_to_rad({"up": 0.0, "right": 90.0, "down": 180.0, "left": -90.0}[way]))


## Puts the character as near to that side of a thing as it can stand; INF when it cannot. The camera glides after a character that
## the test hook has moved, which never happens in play, so it gets a second to arrive before anything is measured.
func _beside_thing(box: Rect2, side: Vector2) -> Vector2:
	var half := absf((box.size / 2.0).dot(side))
	for i in 12:
		var p: Vector2 = box.get_center() + side * (maxf(half - 1.0, 0.3) + i * 0.25)
		if _put(p).distance_to(p) < 0.05:
			for k in 20:
				tick(0.05)
			return p
	return Vector2.INF
