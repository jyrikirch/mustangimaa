extends RefCounted
## FR-004 AC-1/AC-2/AC-3 in the 3D scene (UX-17): the movement actions walk a visible character on the farm, the
## camera follows it, buildings, fences, trees and the world edge stop it, walking into a place changes the core's
## location, and "Kuhu lähme?" walks the character along a route that goes through no obstacle.

const H = preload("res://tests/unit/scene_helpers.gd")
const World = preload("res://src/game/world.gd")
const Main = preload("res://src/game/main.gd")
const Ui = preload("res://src/game/ui.gd")

## The ways on the screen; in the world too while the view looks north, as at the beginning.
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


## The real parts with no main scene around them; frame.call(seconds) moves them on and returns the way the character went.
func _game(t, c) -> Dictionary:
	var w := _world(t, c)
	var ui: CanvasLayer = Ui.new()
	t.root.add_child(ui)
	ui.setup(c)
	ui.refresh(0.016)
	var m = Main.new()
	m.core = c
	m.world = w
	m.ui = ui
	return {"world": w, "ui": ui, "main": m, "frame": func(seconds: float) -> Vector2:
		var from: Vector2 = w.walk_pos
		for i in roundi(seconds * 60.0):
			m._farm_walk(1.0 / 60.0)
			w.show_state(c, 0.0 if Main.STOPPED.has(c.screen()) else 1.0 / 60.0, 1.0 / 60.0)
		return w.walk_pos - from}


func _view(w: Node3D) -> Vector2:
	var ahead: Vector3 = -w.camera().global_basis.z
	return Vector2(ahead.x, ahead.z).normalized()


## The requirements leave this open: with the same key held through a pause the character walks on where it was going, though the view
## stopped half-way. A key pressed anew during the pause goes by the picture. After a trip a held key goes by the picture too.
func test_a_key_held_through_a_pause_keeps_the_way(t) -> void:
	var c = H.core_with_profile("held")
	var g := _game(t, c)
	var w: Node3D = g["world"]
	w.walk_pos = Vector2(-16, 12)
	g["frame"].call(0.1)
	Input.action_press("move_right")
	var way: Vector2 = g["frame"].call(0.5).normalized()
	t.check(way.dot(Vector2.RIGHT) > 0.99, "to the right (%s)" % way)
	c.pause()
	t.check(g["frame"].call(1.0) == Vector2.ZERO, "nobody walks in a pause")
	var view := _view(w)
	t.check(view.dot(way) > 0.1 and view.dot(way) < 0.9, "the view stopped half-way (%s)" % view)
	c.pause_select("continue")
	t.check(g["frame"].call(0.3).normalized().dot(way) > 0.99, "the same way as before the pause")
	c.pause()
	Input.action_release("move_right")
	g["frame"].call(0.6)
	Input.action_press("move_right")
	g["frame"].call(0.1)
	view = _view(w)
	c.pause_select("continue")
	t.check(g["frame"].call(0.2).normalized().dot(view.rotated(PI / 2.0)) > 0.98, "pressed anew in the pause: right on the screen")
	c.travel_to("paddock")
	while not c.travel_state().is_empty():
		c.advance(0.1)
		g["frame"].call(0.1)
	view = _view(w)
	t.check(g["frame"].call(0.3).normalized().dot(view.rotated(PI / 2.0)) > 0.95, "still held after a trip: right on the screen")
	Input.action_release("move_right")
	_done([w, g["ui"]])
	g["main"].free()


## The stable has a lower view. It comes and goes slowly, while the character walks out of the stable's yard into another place.
func test_the_view_of_the_stable_comes_and_goes_gently(t) -> void:
	var c = H.core_with_profile("low")
	var w := _world(t, c)
	c.travel_to("paddock")
	while not c.travel_state().is_empty():
		c.advance(0.1)
		w.show_state(c, 0.1)
	for i in 30:
		w.show_state(c, 0.1)
	w.walk_pos = Vector2(-2, 9.5)
	for i in 60:
		w.show_state(c, 0.1)
	var y: float = w.camera().position.y
	var high := y
	var tilt: float = w.camera().rotation.x
	var worst := [0.0, 0.0]
	for i in 300:
		w.walk(c, Vector2(-1, -0.16), 1.0 / 60.0)
		w.show_state(c, 1.0 / 60.0)
		worst = [maxf(worst[0], absf(w.camera().position.y - y)), maxf(worst[1], rad_to_deg(absf(w.camera().rotation.x - tilt)))]
		y = w.camera().position.y
		tilt = w.camera().rotation.x
	t.check(c.location() == "stall" and high - y > 0.5, "it came into the stable, and the view is lower (%.2f to %.2f m)" % [high, y])
	t.check(worst[0] < 0.03 and worst[1] < 0.4, "in a frame the camera sinks by %.3f m and tilts by %.2f degrees at most" % worst)
	_done([w])


## With its back to a building the character is seen from over its head, not from inside the building.
func test_the_camera_stays_out_of_every_building(t) -> void:
	var c = H.core_with_profile("walls")
	var w := _world(t, c)
	for spot in [["the windmill", Vector2(13.5, -21.3), Vector2(0, -1)], ["the windmill", Vector2(15.8, -19), Vector2(1, 0)],
			["the barn", Vector2(1, -23.6), Vector2(0, -1)], ["the barn", Vector2(6.3, -18), Vector2(1, 0)],
			["the silo", Vector2(-6.4, -25.2), Vector2(0, -1)], ["the stable", Vector2(-18, -5.5), Vector2(0, -1)],
			["the well", Vector2(-12.7, 0.6), Vector2(0, -1)]]:
		w.debug_place_player(spot[1])
		t.check(w.walk_pos == spot[1], "somebody can stand behind %s" % spot[0])
		for i in 60:
			w.show_state(c, 0.05)
		var before: Vector3 = w.camera().position
		var tilt: float = w.camera().rotation_degrees.x
		for i in 80:
			w.walk(c, spot[2], 0.02)
			w.show_state(c, 0.02)
			var at: Vector3 = w.camera().position
			t.check(at.distance_to(before) < 1.0 and absf(w.camera().rotation_degrees.x - tilt) < 1.1, "%s: the camera moves by %.1f m and tilts by %.1f degrees in one frame" % [
				spot[0], at.distance_to(before), w.camera().rotation_degrees.x - tilt])
			t.check(i < 15 or w.camera().is_position_in_frustum(w.player().position + Vector3(0, 1.0, 0)), "%s: the character is not in the picture after %.2f s (%s, %.0f)" % [spot[0], i * 0.02, at - w.player().position, tilt])
			before = at
			tilt = w.camera().rotation_degrees.x
			for k in 5:
				var s: Rect2 = w._buildings.solids[k].grow(-0.4 if k in [2, 3] else 0.0)      # the silo is round, and the windmill's tower is thinner than its low foot
				if s.has_point(Vector2(at.x, at.z)):
					t.check(false, "the camera is in %s at %s" % [spot[0], at])
					_done([w])
					return
	_done([w])


## UX-47: with a wall, a tree or a fence right behind it the standing character is in the picture, with the way ahead and the horizon,
## and a step to the side does not lose it for longer than a moment. The first three places are where it was lost before, each the nearest
## spot where somebody can stand now.
func test_with_the_back_to_something_the_way_ahead_is_seen(t) -> void:
	var c = H.core_with_profile("back")
	var w := _world(t, c)
	var spots := [["a tree", Vector2(-4.5, 28.8), -173.0], ["the edge of the farm", Vector2(-62.3, 15.6), -43.0], ["the south fence", Vector2(-61.8, 33.05), 85.6]]
	for i in w.solids().size():      # the back to every fifth thing, with the view away from it
		var r: Rect2 = w.solids()[i]
		var side: Vector2 = [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN][i % 4]
		if i < 5 or i % 5 == 0:
			spots.append(["thing %d" % i, r.get_center() + side * (absf((r.size / 2.0).dot(side)) + 0.51), World.Map.yaw_of(side)])
	var stood := 0
	for spot in spots:
		if not w._walker.can_stand(spot[1]):
			t.check(spot[0].begins_with("thing"), "nobody can stand at %s, %s" % [spot[0], spot[1]])
			continue
		stood += 1
		for step in ["", "left", "right"]:
			w.debug_place_player(spot[1])
			w._face = spot[2]
			w._cut = true
			var lost := 0
			for i in 45:
				if step != "" and i >= 15:
					w.walk(c, World.Map.direction(float(spot[2]) + (90.0 if step == "left" else -90.0)), 1.0 / 30.0)
				w.show_state(c, 1.0 / 30.0)
				var cam: Camera3D = w.camera()
				lost = 0 if cam.is_position_in_frustum(w.player().position + Vector3(0, 1.0, 0)) else lost + 1
				var down: float = -cam.rotation_degrees.x
				if lost > 10 or down > cam.fov / 2.0 or step == "" and lost > 0:
					t.check(false, "the back to %s, %s: out of the picture for %.2f s, looking down %.0f degrees" % [spot[0], step if step != "" else "standing", lost / 30.0, down])
					break
	t.check(stood > 20, "only %d places were tried" % stood)
	_done([w])


## Right behind the character the camera is not checked any more, so there must be room for it everywhere along the walls: 8 cm at least.
func test_the_camera_fits_between_a_wall_and_the_character(t) -> void:
	var c = H.core_with_profile("fits")
	var w := _world(t, c)
	var tried := 0
	for k in 5:
		var thing: Dictionary = (w.scenery("building") + w.scenery("water"))[k]
		var tris: TriangleMesh = thing["node"].mesh.generate_triangle_mesh()
		var into: Transform3D = thing["transform"].affine_inverse()
		var r: Rect2 = w.solids()[k].grow(0.51)
		for side in [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]:
			if k == 0 and side == Vector2.DOWN:      # the open side of the stable has no wall
				continue
			for i in 21:
				var along: Vector2 = side.orthogonal() * (i / 10.0 - 1.0)
				var at: Vector2 = r.get_center() + (side + along) * r.size / 2.0
				if not w._walker.can_stand(at):
					continue
				tried += 1
				w.debug_place_player(at)
				w._face = World.Map.yaw_of(side)
				w._cut = true
				w.show_state(c, 0.02)
				var cam: Vector3 = w.camera().position
				for a in 8:
					var d := Vector3.RIGHT.rotated(Vector3.UP, a * TAU / 8.0) * 0.08
					if not tris.intersect_segment(into * cam, into * (cam + d)).is_empty():
						t.check(false, "%s: the camera at %s touches the wall behind the character at %s" % [thing["node"].name, cam, at])
						_done([w])
						return
	t.check(tried > 300, "only %d places were tried" % tried)
	_done([w])


## CODE-47, FR-004 AC-8: getting off a few metres from where the character stands, the view is there at once.
func test_getting_off_close_by_the_view_does_not_fly(t) -> void:
	var c = H.core_with_profile("off")
	var w := _world(t, c)
	c.lead_horse_to("paddock")
	H.wait_until(c, func(): return c.location() == "paddock")
	c.lead_horse_to("arena")
	c.answer_choice((c.current_task()["choices"] as Array).find(c.current_task()["answer"]))
	H.wait_until(c, func(): return c.location() == "arena")
	for i in 20:
		w.show_state(c, 0.1)
	for far in [2.0, 5.0, 20.0]:
		w.debug_place_player(World.Map.TRACK_START["pony"][0] + Vector2(far, 1.5))
		t.check(c.mount()["ok"], "mounted")
		for i in 30:
			w.show_state(c, 0.1)
		c.dismount()
		w.show_state(c, 1.0 / 60.0)
		var at: Vector3 = w.camera().position
		var looks: Vector3 = w.camera().rotation
		for i in 60:
			w.show_state(c, 1.0 / 60.0)
		t.check(w.camera().position.distance_to(at) < 0.05 and w.camera().rotation.distance_to(looks) < 0.01,
			"%.0f m from the horse the view flies by %.1f m" % [far, w.camera().position.distance_to(at)])
	_done([w])


## Walking on against a wall, a fence or a tree the character stays in the picture, seen from behind and from as far as always.
func test_facing_a_wall_the_character_is_seen_from_behind(t) -> void:
	var c = H.core_with_profile("nose")
	var w := _world(t, c)
	var fence := World.Map.FARM_FENCE
	for spot in [["the barn", Vector2(-7.0, -16.0), Vector2(1, 0)], ["the barn", Vector2(1, -30), Vector2(0, 1)], ["the stable", Vector2(-18, -10), Vector2(0, 1)],
			["the silo", Vector2(-13, -23), Vector2(1, 0)], ["the windmill", Vector2(19, -19), Vector2(-1, 0)], ["the well", Vector2(-12.7, 6), Vector2(0, -1)],
			["the paddock fence", Vector2(2, -10), Vector2(0, 1)], ["the farm fence", Vector2(fence.end.x - 5.0, 20), Vector2(1, 0)]]:
		w.debug_place_player(spot[1])
		t.check(w.walk_pos == spot[1], "somebody can stand %s before %s" % [spot[1], spot[0]])
		for i in 30:
			w.show_state(c, 0.05)
		for i in 200:
			w.walk(c, spot[2], 0.02)
			w.show_state(c, 0.02)
			if i > 25 and not w.camera().is_position_in_frustum(w.player().position + Vector3(0, 1.2, 0)):
				t.check(false, "facing %s the character is out of the picture after %.1f s" % [spot[0], i * 0.02])
				break
		var off: Vector3 = w.player().position - w.camera().position
		t.check(Vector2(off.x, off.z).length() > 4.0, "facing %s the camera is only %.1f m behind (%s)" % [spot[0], Vector2(off.x, off.z).length(), w.walk_pos])
	_done([w])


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


## Where a walk along the points first goes through something solid, or INF.
func _blocked_at(w: Node3D, pts: Array) -> Vector2:
	for i in pts.size() - 1:
		var n := maxi(1, ceili((pts[i] as Vector2).distance_to(pts[i + 1]) / 0.2))
		for k in n + 1:
			var p: Vector2 = (pts[i] as Vector2).lerp(pts[i + 1], float(k) / n)
			if w.blocked(p):
				return p
	return Vector2.INF


## CODE-21: from open ground, wherever the player has walked, and also from behind the stable.
func test_a_trip_from_open_ground_goes_around_the_buildings(t) -> void:
	var c = H.core_with_profile("open", "3-4")
	var w := _world(t, c)
	var starts := [Vector2(-18, -9), Vector2(-24, -4), Vector2(1, -30), Vector2(10, -25), Vector2(0, -9), Vector2(40, 25),
		Vector2(-55, 20), Vector2(75, -90), Vector2(-30, -90), Vector2(60, 12)]
	for start: Vector2 in starts:
		t.check(not w.blocked(start), "%s is a place to stand" % start)
		for to in World.SPOT:
			var pts: Array = w.route(start, to)
			var bad := _blocked_at(w, pts)
			t.check(bad == Vector2.INF, "%s -> %s goes through an obstacle near %s" % [start, to, bad])
			t.check(pts[0] == start and pts[-1] == World.SPOT[to] and pts.size() < 20, "from the character to the place (%d points)" % pts.size())
	# The way that is really shown, frame by frame, from behind the stable.
	w.walk_pos = starts[0]
	c.travel_to("paddock")
	for i in 40:
		c.advance(0.1)
		w.show_state(c, 0.1)
		var p := Vector2(w.player().position.x, w.player().position.z)
		if w.blocked(p):
			t.check(false, "the character is seen inside something at %s" % p)
			break
	t.check(w.place_at(w.walk_pos) == "paddock", "it arrives")
	_done([w])


## CODE-51: also from right against a building, a fence, a tree or anything else solid the way goes through nothing, to every place. The
## character that leads the horse takes the same way.
func test_a_trip_from_right_against_something_goes_through_nothing(t) -> void:
	var c = H.core_with_profile("pressed", "3-4")
	var w := _world(t, c)
	var tried := 0
	for r: Rect2 in w.solids():
		for side in [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]:
			for along in [-0.9, 0.0, 0.7] if maxf(r.size.x, r.size.y) > 2.5 else [0.0]:
				var from: Vector2 = r.get_center() + (side + side.orthogonal() * along) * r.size / 2.0 + side * 0.505
				if not w._walker.can_stand(from):
					continue
				tried += 1
				for to in World.SPOT:
					var pts: Array = w.route(from, to)
					t.check(pts[0] == from and pts[-1] == World.SPOT[to], "%s -> %s: from the character to the place" % [from, to])
					for i in pts.size() - 1:
						if not w._walker.clear(pts[i], pts[i + 1]):
							t.check(false, "%s -> %s goes through something between %s and %s" % [from, to, pts[i], pts[i + 1]])
							break
	t.check(tried > 600,"only %d places were tried" % tried)
	_done([w])


## CODE-50: the first step after grooming ends the look at the horse. The view then begins to the north, behind where the character
## stood, and turns as gently as always (FR-004 AC-4), whatever way the step goes.
func test_walking_right_after_grooming_turns_the_view_gently(t) -> void:
	var c = H.core_with_profile("groomed")
	var w := _world(t, c)
	for way in [Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1)]:
		c.begin_care("brush")
		w.show_state(c, 0.1)
		for i in 60:
			if c.care_stroke(true) >= 1.0:
				break
		for e in c.drain_events():
			w.on_event(e)
		w.show_state(c, 0.1)
		t.check(not w._on_foot, "the groomed horse is still looked at")
		var yaw := 90.0
		var rate := 0.0
		var turned := 0.0
		for i in 150:
			w.walk(c, way, 1.0 / 60.0)
			w.show_state(c, 1.0 / 60.0)
			var view := _view(w)
			var now: float = World.Map.yaw_of(view)
			var by := wrapf(now - yaw, -180.0, 180.0)
			if i == 0:
				t.check(absf(by) < 1.0, "walking %s: the first picture looks to the north (%.0f degrees off)" % [way, by])
			t.check(absf(by * 60.0) <= 120.5 and absf(by * 60.0 - rate) <= 10.5, "walking %s, picture %d: the view turns by %.1f degrees after %.1f" % [way, i, by, rate / 60.0])
			yaw = now
			rate = by * 60.0
			turned += by
			if i == 90 and way.y == 0.0 or i == 149:
				t.check(view.dot(way) > cos(deg_to_rad(10.0)), "walking %s: after %.1f s the view is behind the character (%s)" % [way, i / 60.0, view])
		t.check(absf(turned) < 182.0, "walking %s: the view turned by %.0f degrees" % [way, turned])
	_done([w])


## CODE-17: after brushing the first step is seen at once and the character does not jump.
func test_after_brushing_the_first_step_moves_the_character(t) -> void:
	var c = H.core_with_profile("groom")
	var w := _world(t, c)
	c.begin_care("brush")
	w.show_state(c, 0.1)
	for i in 60:
		if c.care_stroke(true) >= 1.0:
			break
	for e in c.drain_events():
		w.on_event(e)
	w.show_state(c, 0.1)
	var last: Vector3 = w.player().position
	for i in 10:
		w.walk(c, Vector2(1, 0), 0.05)
		w.show_state(c, 0.05)
		var step: float = w.player().position.x - last.x
		t.check(step > 0.15 and w.player().position.distance_to(last) < 0.4, "step %d moves it by %.2f m" % [i + 1, step])
		last = w.player().position
	_done([w])


## CODE-18: a horse with tummy ache is led on its feet and lies down where it stops.
func test_a_sick_horse_walks_when_it_is_led(t) -> void:
	var c = H.core_with_profile("sick")
	var w := _world(t, c)
	for i in 4:
		c.feed("carrot")
	for i in 40:
		c.advance(0.1)
		w.show_state(c, 0.1)
	var h: Node3D = w.horse_node(c.selected_horse())
	var lying: float = h.bone("Torso").origin.y
	c.lead_horse_to("paddock")
	var hoof := []
	var back := []
	while not c.travel_state().is_empty():
		c.advance(1.0 / 30.0)
		w.show_state(c, 1.0 / 30.0)
		if h.speed > 0.3 and c.travel_state().get("progress", 1.0) > 0.2:
			hoof.append(h.bone("FF.L").origin.y)
			back.append(h.bone("Torso").origin.y)
	t.check(back.size() > 30 and back.min() > lying + 0.3, "it is on its feet all the way")
	t.check(hoof.max() - hoof.min() > 0.05, "and its legs move")
	for i in 40:
		c.advance(0.1)
		w.show_state(c, 0.1)
	t.check(absf(h.bone("Torso").origin.y - lying) < 0.05, "it lies down again where it stops")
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
			var bad := _blocked_at(w, w.route(World.SPOT[from], to))
			if bad != Vector2.INF:
				t.check(false, "route %s -> %s goes through an obstacle near %s" % [from, to, bad])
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
