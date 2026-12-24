extends "res://tests/acceptance/game/scene_suite.gd"
## FR-031: the walking character and the rider are human models; seat, helmet, saddle and reins stay where they belong.

const TOUCH := 0.05            # m, the largest seat gap (AC-2)
const TACK := ["rider", "helmet", "saddle", "saddle_cloth", "reins"]


func define() -> void:
	test("FR-031 / AC-1: the walking character is a 1.3-1.5 m skinned human that walks, stands and looks where it goes", "t_ac1")
	test("FR-031 / AC-2: the rider sits in the saddle (gap up to 5 cm) with a leg on each side at every speed and in the jump", "t_ac2")
	test("FR-031 / AC-3: the helmet is on the rider's head and moves with it at every speed and in the jump", "t_ac3")
	test("FR-031 / AC-4: saddle and cloth move with the back, the reins reach from both hands to the horse's mouth", "t_ac4_tack")
	test("FR-031 / AC-4 and FR-013 / AC-2: turning moves the hands and the reins", "t_ac4_turn")
	test("FR-031 / AC-5: skin and hair of the character and the rider are those of the chosen face", "t_ac5")


func t_ac1():
	if not await fresh():
		return done()
	core.travel_to("paddock")
	_until_location("paddock")
	await steps(0.6)
	var b := human_body(world.player(), "the walking character")
	if b == null:
		return done()
	expect(b.vertex_count() >= 1000, "the character's mesh has only %d vertices" % b.vertex_count())
	for g in Body.drawn(world.player()):
		expect(not Body.plain_shape(g), "%s of the character is a plain shape" % g.name)
	var all := b.all_vertices()
	var tall := b.highest(all) - b.lowest(all)
	expect(tall >= 1.3 and tall <= 1.5, "the character is %.2f m tall, expected 1.3-1.5 m" % tall)
	var seen := {}
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		var from: Vector3 = b.skeleton.global_transform.origin
		Input.action_press(action)
		await steps(0.4)
		var feet := []
		for i in 40:
			await step()
			feet.append(_feet(b))
		var way: Vector3 = b.skeleton.global_transform.origin - from
		way.y = 0.0
		Input.action_release(action)
		if way.length() < 0.8:
			continue    # something stands in the way here
		seen[action] = true
		expect(b.forward().dot(way.normalized()) > 0.85, "%s: the character looks elsewhere than it walks" % action)
		for i in 2:
			expect(span(feet.map(func(f): return f[i])) > 0.12, "%s: the character slides, foot %d does not step" % [action, i])
	expect(seen.size() >= 2, "the character walked in only %d directions" % seen.size())
	await steps(0.8)
	var still := []
	var life := 0.0
	var chest := b.bone("Head")
	for i in 40:
		await step(0.05)
		still.append(_feet(b))
		life = maxf(life, maxf(b.bone("Head").distance_to(chest), b.bone("Wrist.L").distance_to(b.bone("Hips")) - chest.distance_to(b.bone("Hips"))))
	for i in 2:
		expect(span(still.map(func(f): return f[i])) < 0.04, "the feet go on moving when the character stands")
	expect(life > 0.0005, "the standing character is frozen")
	return done()


## How far each foot is ahead of the body.
func _feet(b: Body) -> Array:
	var o := b.skeleton.global_transform.origin
	return [(b.bone("Foot.L") - o).dot(b.forward()), (b.bone("Foot.R") - o).dot(b.forward())]


## Rides Ponirada through halt, walk, trot, canter and one clean jump, and calls look(situation) all the way.
func _whole_ride(look: Callable) -> void:
	for part in ["halt", "walk", "trot", "canter"]:
		set_gait(part)
		for i in 20:
			await step(1.0 / 40.0)
			look.call(part)
			if has_problems():
				return
	var target: int = core.ride_state()["obstacles_cleared"]
	var pressed := false
	for i in 400:
		var st: Dictionary = core.ride_state()
		if not pressed and float(st["takeoff_in"]) <= 0.0:
			core.ride_input("jump")
			pressed = true
		await step(1.0 / 40.0)
		look.call("jump")
		if has_problems():
			return
		if int(st["obstacles_cleared"]) > target and float(st["progress"]) * 58.0 > 15.0:
			return
	fail("the horse did not get over the first obstacle")


func _mounted(type := "horse") -> bool:
	return await fresh("7-9", type) and offers(TACK) and await start_ride("pony")


## The horse's own "up" at the saddle; the back tilts in the jump.
func _back_up(horse: Body) -> Vector3:
	return (horse.bone_turn("Torso") * Vector3.UP).normalized()


func t_ac2():
	for type in ["horse", "pony"]:
		if not await _mounted(type):
			return done()
		var horse := horse_body()
		var r := human_body(world.rider(), "the rider")
		if horse == null or r == null:
			return done()
		if not expect(world.saddle() is MeshInstance3D and world.saddle().is_visible_in_tree(), "there is no saddle"):
			return done()
		for g in Body.drawn(world.rider()):
			if g is MeshInstance3D and g.skin != null:
				expect(not Body.plain_shape(g), "%s of the rider is a plain shape" % g.name)
		var seat := _seat_triangles(r)
		await _whole_ride(func(what): _check_seat(horse, r, seat, "%s, %s" % [type, what]))
		if has_problems():
			break
	return done()


## Triangles of the rider's seat: those that follow the pelvis or the top of the thighs.
func _seat_triangles(r: Body) -> Array:
	var near := {}
	for v in r.group(PELVIS):
		near[v[3]] = true
	var out := []
	for s in r.surfaces:
		for i in range(0, s["tris"].size(), 3):
			var t := [s["verts"][s["tris"][i]], s["verts"][s["tris"][i + 1]], s["verts"][s["tris"][i + 2]]]
			if t.all(func(v): return near.has(v[3])):
				out.append(t)
	return out


func _check_seat(horse: Body, r: Body, seat: Array, what: String) -> void:
	var up := _back_up(horse)
	var hips := r.bone("Hips")
	var side := horse.left()
	var ahead := side.cross(up).normalized()
	var saddle := Body.triangles(world.saddle())
	var skin := {}
	var gap := INF
	for z in [-0.08, -0.04, 0.0, 0.04]:
		for x in [-0.03, 0.03]:
			var o: Vector3 = hips + ahead * z + side * x + up * 0.05
			var bottom := -INF
			for t in seat:
				for v in t:
					if not skin.has(v[3]):
						skin[v[3]] = r.point(v)
				var hit = Geometry3D.ray_intersects_triangle(o, -up, skin[t[0][3]], skin[t[1][3]], skin[t[2][3]])
				if hit != null:
					bottom = maxf(bottom, o.distance_to(hit))
			var top := INF
			for i in range(0, saddle.size(), 3):
				var hit = Geometry3D.ray_intersects_triangle(o, -up, saddle[i], saddle[i + 1], saddle[i + 2])
				if hit != null:
					top = minf(top, o.distance_to(hit))
			if bottom > -INF and top < INF:
				gap = minf(gap, top - bottom)
	if expect(gap < INF, "%s: the rider is not above the saddle" % what):
		expect(gap <= TOUCH + 0.003, "%s: the rider floats %.0f cm above the saddle" % [what, gap * 100.0])
		expect(gap >= -TOUCH - 0.003, "%s: the rider sinks %.0f cm into the saddle" % [what, -gap * 100.0])
	var mid := horse.bone("Torso2")
	for s in [["L", 1.0], ["R", -1.0]]:
		for bone in ["LowerLeg.", "Foot."]:
			var x: float = (r.bone(bone + s[0]) - mid).dot(side) * s[1]
			expect(x > 0.12, "%s: the rider's %s is not on its own side of the horse (%.2f m)" % [what, bone + s[0], x])


func t_ac3():
	if not await _mounted():
		return done()
	var r := human_body(world.rider(), "the rider")
	if r == null:
		return done()
	var h = world.helmet()
	if not expect(h is Node3D and h.is_visible_in_tree() and not Body.drawn(h).is_empty(), "the rider has no visible helmet"):
		return done()
	var first := [null]
	await _whole_ride(func(what):
		var head := r.bone_transform("Head")
		var box := Body.world_box(h)
		if first[0] == null:
			first[0] = head.affine_inverse() * h.global_transform
			var crown := r.highest(r.group(["Head"]))
			var middle := box.get_center()
			expect(flat(middle).distance_to(flat(head.origin)) < 0.15, "the helmet is beside the head")
			expect(box.end.y > crown - 0.02 and box.position.y < crown, "the helmet does not cover the top of the head")
		var now: Transform3D = head * first[0]
		expect(now.origin.distance_to(h.global_position) < 0.01, "%s: the helmet slips off the head" % what)
		expect(now.basis.get_rotation_quaternion().angle_to(h.global_basis.get_rotation_quaternion()) < 0.05, "%s: the helmet does not turn with the head" % what))
	return done()


func t_ac4_tack():
	if not await _mounted():
		return done()
	var horse := horse_body()
	var r := human_body(world.rider(), "the rider")
	if horse == null or r == null:
		return done()
	var parts := {"saddle": world.saddle(), "saddle cloth": world.saddle_cloth()}
	for p in parts:
		if not expect(parts[p] is MeshInstance3D and parts[p].is_visible_in_tree() and parts[p].mesh != null, "there is no %s" % p):
			return done()
		expect(not Body.plain_shape(parts[p]), "the %s is a plain shape" % p)
	var reins: Array = world.reins()
	if not expect(not reins.is_empty() and reins.all(func(n): return n is MeshInstance3D), "there are no reins"):
		return done()
	var first := {}
	await _whole_ride(func(what):
		var back := horse.bone_transform("Torso")
		for p in parts:
			var c := _centre(Body.triangles(parts[p]))
			if not first.has(p):
				first[p] = back.affine_inverse() * c
				expect(c.distance_to(horse.bone("Torso")) < 0.8, "the %s is not on the horse's back" % p)
			expect((back * (first[p] as Vector3)).distance_to(c) < 0.05, "%s: the %s does not move with the back" % [what, p])
		var points := PackedVector3Array()
		for n in reins:
			if n.is_visible_in_tree() and n.mesh != null:
				points.append_array(Body.triangles(n))
		# The nose tip: the head point farthest along the head bone. The bit is behind it, on both sides.
		var nose := _nose(horse)
		for s in [["L", 1.0], ["R", -1.0]]:
			var hand: Vector3 = r.bone("Middle1." + s[0])
			expect(_nearest(points, hand) < 0.12, "%s: no rein reaches the hand %s" % [what, s[0]])
			var side := points.duplicate()
			var mine := PackedVector3Array()
			for q in side:
				if (q - nose).dot(horse.left()) * s[1] > 0.0:
					mine.append(q)
			expect(_nearest(mine, nose) < 0.28, "%s: no rein reaches the horse's mouth on side %s" % [what, s[0]]))
	return done()


func _nose(horse: Body) -> Vector3:
	var along := horse.bone_transform("Head").basis.y.normalized()
	var best := horse.bone("Head")
	var far := -INF
	for v in horse.group(["Head"]):
		var p := horse.point(v)
		if p.dot(along) > far:
			far = p.dot(along)
			best = p
	return best


func _centre(tris: PackedVector3Array) -> Vector3:
	var c := Vector3.ZERO
	for p in tris:
		c += p
	return c / maxi(1, tris.size())


func _nearest(points: PackedVector3Array, to: Vector3) -> float:
	var d := INF
	for p in points:
		d = minf(d, p.distance_to(to))
	return d


func t_ac4_turn():
	if not await _mounted():
		return done()
	var horse := horse_body()
	var r := human_body(world.rider(), "the rider")
	if horse == null or r == null:
		return done()
	await steps(0.6)
	var where := {}
	for turn in ["", "right", "left"]:
		if turn != "":
			core.ride_input(turn, true)
		await steps(0.5)
		var points := PackedVector3Array()
		for n in world.reins():
			points.append_array(Body.triangles(n))
		var inv := horse.bone_transform("Torso").affine_inverse().orthonormalized()
		where[turn] = {"L": inv * r.bone("Wrist.L"), "R": inv * r.bone("Wrist.R"), "reins": inv * _centre(points)}
		if turn != "":
			core.ride_input(turn, false)
		await steps(0.6)
	for turn in ["right", "left"]:
		var hand := maxf(where[turn]["L"].distance_to(where[""]["L"]), where[turn]["R"].distance_to(where[""]["R"]))
		expect(hand > 0.03, "turning %s moves the hands only %.1f cm" % [turn, hand * 100.0])
		expect(where[turn]["reins"].distance_to(where[""]["reins"]) > 0.008, "turning %s does not move the reins" % turn)
	expect(maxf(where["left"]["L"].distance_to(where["right"]["L"]), where["left"]["R"].distance_to(where["right"]["R"])) > 0.03,
		"the hands do the same when turning left and right")
	return done()


## The face pictures (assets/ui/faces) are what the child chose: the big circle is the skin, the first shape the hair.
func _portrait(gender: String, face: String) -> Dictionary:
	var svg := FileAccess.get_file_as_string("res://assets/ui/faces/%s_%s.svg" % [gender, face])
	var fills := RegEx.create_from_string("<(circle|path)[^>]*fill=\"(#[0-9a-fA-F]{6})\"")
	var out := {}
	for m in fills.search_all(svg):
		var key := "skin" if m.get_string(1) == "circle" else "hair"
		if not out.has(key):
			out[key] = Color.html(m.get_string(2))
	return out


func t_ac5():
	var seen := {}
	for age in PLAYERS:
		if not await fresh(age) or not offers(["rider"]):
			return done()
		var p: Dictionary = PLAYERS[age]
		var want := _portrait(p["gender"], p["face"])
		for who in ["character", "rider"]:
			if who == "rider" and not await start_ride("pony"):
				return done()
			var b := human_body(world.player() if who == "character" else world.rider(), "the " + who)
			if b == null:
				return done()
			var skin := b.main_surface(b.group(HANDS["L"] + HANDS["R"]))
			var got := {"skin": b.colour(skin), "hair": b.colour(_hair(b))}
			for part in got:
				if not expect(got[part] != null, "%s: the %s must be a StandardMaterial3D so its colour can be read" % [who, part]):
					continue
				var d := Body.delta_e(got[part], want[part])
				expect(d <= 20.0, "%s with %s: the %s is %s, on the chosen picture %s (ΔE %.0f)" % [who, p["face"], part,
					got[part].to_html(false), want[part].to_html(false), d])
				seen[part + got[part].to_html(false)] = true
	expect(seen.size() >= 5, "different faces must give different skin and hair, seen only %s" % [seen.keys()])
	return done()


## Hair: of the head's surfaces, the one with the highest top that is not skin.
func _hair(b: Body) -> int:
	var skin := b.main_surface(b.group(HANDS["L"] + HANDS["R"]))
	var skin_colour = b.colour(skin)
	var tops := {}
	for v in b.group(["Head"]):
		tops[v[2]] = maxf(tops.get(v[2], -INF), b.point(v).y)
	var best := -1
	for s in tops:
		var c = b.colour(s)
		if c != null and skin_colour != null and Body.delta_e(c, skin_colour) < 1.0:
			continue
		if best < 0 or tops[s] > tops[best]:
			best = s
	return best
