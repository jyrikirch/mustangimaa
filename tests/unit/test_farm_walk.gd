extends RefCounted
## FR-004 AC-1/AC-2/AC-3 in the 3D scene (UX-17): the movement actions walk a visible character on the farm, the
## camera follows it, buildings, fences, trees and the world edge stop it, walking into a place changes the core's
## location, and "Kuhu lähme?" walks the character along a route that goes through no obstacle.

const H = preload("res://tests/unit/scene_helpers.gd")
const World = preload("res://src/game/world.gd")
const Main = preload("res://src/game/main.gd")
const Ui = preload("res://src/game/ui.gd")

const ACTIONS := {"move_up": Vector2(0, -1), "move_down": Vector2(0, 1), "move_left": Vector2(-1, 0),
	"move_right": Vector2(1, 0)}


func _world(t, c) -> Node3D:
	var w: Node3D = World.new()
	t.root.add_child(w)
	w.show_state(c, 0.016)
	return w


func _done(nodes: Array) -> void:
	for n in nodes:
		n.get_parent().remove_child(n)
		n.free()


func _walk(w: Node3D, c, dir: Vector2, seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		w.walk(c, dir, 0.1)
		left -= 0.1


func test_the_movement_keys_walk_the_character_and_the_camera_follows(t) -> void:
	var c = H.core_with_profile("walk")
	var w := _world(t, c)
	var ui: CanvasLayer = Ui.new()
	t.root.add_child(ui)
	ui.setup(c)
	ui.refresh(0.016)
	var m = Main.new()
	m.core = c
	m.world = w
	m.ui = ui
	t.check(w.has_method("walk") and m.has_method("_farm_walk"), "the world walks a character and main feeds it")
	if not (w.has_method("walk") and m.has_method("_farm_walk")):
		_done([w, ui])
		m.free()
		return
	t.check(w.player().visible, "a character is shown on the farm")
	for action in ACTIONS:
		# The keys of every movement action (arrow, WASD and the gamepad) are mapped; holding the action walks.
		var keys := InputMap.action_get_events(action).filter(func(e): return e is InputEventKey)
		t.check(keys.size() >= 2, "%s has an arrow key and a WASD key" % action)
		w.walk_pos = Vector2(-16, 12)   # in the open yard south of the stall
		var before: Vector2 = w.walk_pos
		Input.action_press(action)
		for i in 5:
			m._farm_walk(0.1)
		Input.action_release(action)
		var moved: Vector2 = w.walk_pos - before
		t.check(moved.length() > 1.0 and moved.normalized().dot(ACTIONS[action]) > 0.9,
			"%s walked the character the right way (moved %s)" % [action, moved])
	m._farm_walk(0.1)
	var still: Vector2 = w.walk_pos
	m._farm_walk(0.5)
	t.check(w.walk_pos == still, "the character stops when no key is held")
	for i in 60:
		w.show_state(c, 0.1)
	var p: Vector3 = w.player().position
	var cam: Camera3D = w.camera()
	var behind: Vector3 = cam.position - p
	t.check(behind.y > 1.0 and Vector2(behind.x, behind.z).length() < 12.0 and behind.z > 0.0,
		"the camera is behind and above the character (offset %s)" % behind)
	t.check((-cam.global_transform.basis.z).dot((p - cam.position).normalized()) > 0.9, "the camera looks at it")
	_done([w, ui])
	m.free()


func test_no_building_fence_or_tree_can_be_walked_through(t) -> void:
	var c = H.core_with_profile("solid")
	var w := _world(t, c)
	if not w.has_method("solids"):
		t.check(false, "the world has colliders")
		_done([w])
		return
	var solids: Array = w.solids()
	t.check(solids.size() >= 12, "stable, trough, fence segments and trees have colliders (%d)" % solids.size())
	var tried := 0
	for r: Rect2 in solids:
		var mid := r.get_center()
		for side in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			var start: Vector2 = mid + side * (Vector2(r.size.x, r.size.y) * 0.5 + Vector2.ONE * 1.5)
			if w.blocked(start) or not World.BOUNDS.has_point(start):
				continue
			tried += 1
			w.walk_pos = start
			_walk(w, c, -side, 4.0)
			var past: float = (w.walk_pos - mid).dot(side)
			if past <= 0.0 or w.blocked(w.walk_pos):
				t.check(false, "walked through the obstacle at %s from side %s (ended at %s)" % [r, side, w.walk_pos])
				_done([w])
				return
	t.check(tried >= solids.size() * 2, "walked against the obstacles from %d sides" % tried)
	_done([w])


func test_the_character_cannot_leave_the_world(t) -> void:
	var c = H.core_with_profile("edge")
	var w := _world(t, c)
	if not w.has_method("walk"):
		t.check(false, "the world walks a character")
		_done([w])
		return
	for dir in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, 1), Vector2(-1, -1)]:
		w.walk_pos = Vector2(-16, 12)
		_walk(w, c, dir, 120.0)
		t.check(World.BOUNDS.has_point(w.walk_pos), "still on the ground after walking %s: %s" % [dir, w.walk_pos])
	_done([w])


func test_walking_into_a_place_takes_the_player_there(t) -> void:
	var c = H.core_with_profile("arrive")
	var w := _world(t, c)
	if not w.has_method("walk"):
		t.check(false, "the world walks a character")
		_done([w])
		return
	t.check(c.location() == "stall", "starts in the stall")
	w.walk_pos = Vector2(0, 10)        # south of the paddock gate
	_walk(w, c, Vector2(0, -1), 2.0)
	t.check(c.location() == "paddock", "walked through the gate into the paddock (at %s)" % w.walk_pos)
	t.check(c.horse_location() == "stall", "the horse stays where it was")
	_done([w])


func test_where_shall_we_go_walks_the_character_around_every_obstacle(t) -> void:
	var c = H.core_with_profile("route", "3-4")
	var w := _world(t, c)
	if not w.has_method("route"):
		t.check(false, "the world has walking routes")
		_done([w])
		return
	for from in World.SPOT:
		for to in World.SPOT:
			if from == to:
				continue
			var pts: Array = w.route(World.SPOT[from], from, to)
			for i in pts.size() - 1:
				var a: Vector2 = pts[i]
				var b: Vector2 = pts[i + 1]
				var n := int(ceil(a.distance_to(b) / 0.2))
				for k in n + 1:
					if w.blocked(a.lerp(b, float(k) / float(maxi(n, 1)))):
						t.check(false, "route %s -> %s goes through an obstacle near %s" % [from, to, a.lerp(b, float(k) / n)])
						_done([w])
						return
	var seen := {}
	for place in ["paddock", "meadow", "stall"]:
		c.travel_to(place)
		var start: Vector2 = w.walk_pos
		var moved_midway := false
		for i in 40:
			c.advance(0.1)
			w.show_state(c, 0.1)
			if not c.travel_state().is_empty() and w.walk_pos.distance_to(start) > 1.0:
				moved_midway = true
		t.check(moved_midway, "the character walks during the trip to %s" % place)
		t.check(c.location() == place and w.place_at(w.walk_pos) == place,
			"arrived in %s (at %s)" % [place, w.walk_pos])
		seen[place] = true
	t.check(seen.size() == 3, "visited three places")
	_done([w])


func test_the_character_is_hidden_while_riding(t) -> void:
	var c = H.core_with_profile("ride")
	var w := _world(t, c)
	if not w.has_method("player"):
		t.check(false, "the world has a character")
		_done([w])
		return
	t.check(H.mounted_in_arena(c), "mounted in the arena")
	w.show_state(c, 0.1)
	t.check(not w.player().visible, "the walking character is hidden while mounted (the rider is shown)")
	c.dismount()
	w.show_state(c, 0.1)
	t.check(w.player().visible, "shown again after dismounting")
	t.check(w.place_at(w.walk_pos) == "arena", "standing in the arena after dismounting")
	_done([w])
