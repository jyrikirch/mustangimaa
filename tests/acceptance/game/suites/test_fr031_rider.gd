extends "res://tests/acceptance/game/scene_suite.gd"
## FR-031: the walking character and the rider are human models; seat, helmet, saddle and reins stay where they belong.

const TOUCH := 0.05            # m, the largest seat gap (AC-2)
const TACK := ["rider", "helmet", "saddle", "saddle_cloth", "reins"]


func define() -> void:
	test("FR-031 / AC-1: the walking character is a 1.3-1.5 m skinned human that walks, stands and looks where it goes", "t_ac1")
	test("FR-031 / AC-2: the rider sits in the saddle (gap up to 5 cm) with a leg on each side at every speed and in the jump", "t_ac2")
	test("FR-031 / AC-3: the helmet is on the rider's head and moves with it at every speed, in a clean jump and when the rail falls, horse and pony", "t_ac3")
	test("FR-031 / AC-4: saddle and cloth move with the back, the reins reach from both hands to the horse's mouth, also when the rail falls, horse and pony", "t_ac4_tack")
	test("FR-031 / AC-4 and AC-7: seen from the side both reins are one unbroken line from hand to mouth in walk, trot, canter, clean jump and knocked-down rail, horse and pony", "t_ac4_reins")
	test("FR-031 / AC-4 and FR-013 / AC-2: turning moves the hands and the reins", "t_ac4_turn")
	test("FR-031 / AC-5: skin and hair of the character and the rider are those of the chosen face", "t_ac5")
	test("FR-031 / AC-6: blond hair is a natural blond on every face picture and on the model of a girl and a boy", "t_ac6")
	test("FR-031 / AC-7: the rider leans 20-45° forward over the rail, never back in the air, smoothly, and sits as usual a second after landing", "t_ac7")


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


## Rides Ponirada through halt, walk, trot, canter and one jump, and calls look(situation) all the way. early: how long before
## the ideal moment jump is pressed, in jump windows; over 1 knocks the rail down.
func _whole_ride(look: Callable, early := 0.0) -> void:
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
		if not pressed and float(st["takeoff_in"]) <= early * core.jump_window("7-9"):
			core.ride_input("jump")
			pressed = true
		await step(1.0 / 40.0)
		look.call("jump" if early == 0.0 else "jump with the rail knocked down")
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
	for ride in [["horse", 0.0], ["pony", 1.4]]:
		if not await _mounted(ride[0]):
			break
		await _helmet_stays(ride[1])
	return done()


func _helmet_stays(early: float) -> void:
	var r := human_body(world.rider(), "the rider")
	if r == null:
		return
	var h = world.helmet()
	if not expect(h is Node3D and h.is_visible_in_tree() and not Body.drawn(h).is_empty(), "the rider has no visible helmet"):
		return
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
		expect(now.basis.get_rotation_quaternion().angle_to(h.global_basis.get_rotation_quaternion()) < 0.05, "%s: the helmet does not turn with the head" % what), early)


func t_ac4_tack():
	for ride in [["horse", 0.0], ["pony", 1.4]]:
		if not await _mounted(ride[0]):
			break
		await _tack_stays(ride[1])
	return done()


func _tack_stays(early: float) -> void:
	var horse := horse_body()
	var r := human_body(world.rider(), "the rider")
	if horse == null or r == null:
		return
	var parts := {"saddle": world.saddle(), "saddle cloth": world.saddle_cloth()}
	for p in parts:
		if not expect(parts[p] is MeshInstance3D and parts[p].is_visible_in_tree() and parts[p].mesh != null, "there is no %s" % p):
			return
		expect(not Body.plain_shape(parts[p]), "the %s is a plain shape" % p)
	var reins: Array = world.reins()
	if not expect(not reins.is_empty() and reins.all(func(n): return n is MeshInstance3D), "there are no reins"):
		return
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
			expect(_nearest(mine, nose) < 0.28, "%s: no rein reaches the horse's mouth on side %s" % [what, s[0]]), early)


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


# The reins all the way (AC-4, and AC-7 in the lean): somebody stands beside the horse and looks at each rein.

const JOIN := 0.02             # m, a larger gap between two pieces is a break
const HIDDEN := 4              # cm of a rein that a lock of the mane may cover


## What a rein can disappear in: triangles of the head, neck, mane, shoulders and trunk, as vertex refs.
func _front(horse: Body) -> Array:
	var near := {}
	for v in horse.group(NECK + BARREL + ["Head"]):
		near[v[3]] = true
	var out := []
	for s in horse.surfaces:
		for i in range(0, s["tris"].size(), 3):
			var t := [s["verts"][s["tris"][i]], s["verts"][s["tris"][i + 1]], s["verts"][s["tris"][i + 2]]]
			if t.any(func(v): return near.has(v[3])):
				out.append(t)
	return out


## Points every 2 cm along the edges of the reins, and a number for each; points with the same number hang together
## without a gap over JOIN.
func _rein_points() -> Array:
	var pts := PackedVector3Array()
	var links := []
	var known := {}
	for n in world.reins():
		if not n.is_visible_in_tree() or n.mesh == null:
			continue
		var tris := Body.triangles(n)
		for i in range(0, tris.size(), 3):
			for e in [[0, 1], [1, 2], [2, 0]]:
				var a: Vector3 = tris[i + e[0]]
				var b: Vector3 = tris[i + e[1]]
				var parts := maxi(1, ceili(a.distance_to(b) / 0.02))
				var last := -1
				for k in parts + 1:
					var p := a.lerp(b, float(k) / parts)
					var id := [n.get_instance_id(), p.snapped(Vector3.ONE * 0.006)]
					if not known.has(id):
						known[id] = pts.size()
						pts.append(p)
					if last >= 0 and last != known[id]:
						links.append([last, known[id]])
					last = known[id]
	var root := range(pts.size())
	var find := func(i: int) -> int:
		while root[i] != i:
			root[i] = root[root[i]]
			i = root[i]
		return i
	for l in links:
		root[find.call(l[0])] = find.call(l[1])
	var cells := {}
	for i in pts.size():
		var c := Vector3i((pts[i] / JOIN).floor())
		for x in [-1, 0, 1]:
			for y in [-1, 0, 1]:
				for z in [-1, 0, 1]:
					for j in cells.get(c + Vector3i(x, y, z), []):
						if pts[i].distance_to(pts[j]) <= JOIN:
							root[find.call(i)] = find.call(j)
		if not cells.has(c):
			cells[c] = []
		cells[c].append(i)
	return [pts, root.map(func(i): return find.call(i))]


## Seen from the side: how far along the horse, how high, and how far out towards the one who looks.
static func _beside(p: Vector3, ahead: Vector3, out: Vector3) -> Vector3:
	return Vector3(p.dot(ahead), p.y, p.dot(out))


func _check_reins(horse: Body, r: Body, front: Array, what: String) -> void:
	var found := _rein_points()
	var pts: PackedVector3Array = found[0]
	var nose := _nose(horse)
	var mid := horse.bone("Torso2")
	var ahead := horse.forward()
	var skin := {}
	for t in front:
		for v in t:
			if not skin.has(v[3]):
				skin[v[3]] = horse.point(v)
	for s in [["L", 1.0], ["R", -1.0]]:
		var out: Vector3 = horse.left() * s[1]
		var hand := r.bone("Middle1." + s[0])
		var at_hand := {}
		var at_mouth := {}
		for i in pts.size():
			if pts[i].distance_to(hand) < 0.12:
				at_hand[found[1][i]] = true
			if pts[i].distance_to(nose) < 0.28 and (pts[i] - nose).dot(out) > 0.0:
				at_mouth[found[1][i]] = true
		expect(at_hand.keys().any(func(k): return at_mouth.has(k)), "%s: the rein %s is not one piece from the hand to the mouth" % [what, s[0]])
		var cells := {}       # 5 cm squares of the side view -> triangles of the horse there
		for t in front:
			var a := _beside(skin[t[0][3]] - mid, ahead, out)
			var b := _beside(skin[t[1][3]] - mid, ahead, out)
			var c := _beside(skin[t[2][3]] - mid, ahead, out)
			var lo := (Vector2(minf(a.x, minf(b.x, c.x)), minf(a.y, minf(b.y, c.y))) / 0.05).floor()
			var hi := (Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.y, maxf(b.y, c.y))) / 0.05).floor()
			for x in range(int(lo.x), int(hi.x) + 1):
				for y in range(int(lo.y), int(hi.y) + 1):
					if not cells.has(Vector2i(x, y)):
						cells[Vector2i(x, y)] = []
					cells[Vector2i(x, y)].append([a, b, c])
		var line := {}        # every cm along the horse where this rein is seen
		var deep := 0.0
		for i in pts.size():
			var p := _beside(pts[i] - mid, ahead, out)
			if p.z < 0.0:
				continue          # on the other side of the horse
			var cover := 0.0
			for t in cells.get(Vector2i((Vector2(p.x, p.y) / 0.05).floor()), []):
				var hit = Geometry3D.ray_intersects_triangle(p, Vector3(0, 0, 1), t[0], t[1], t[2])
				if hit != null:
					cover = maxf(cover, hit.z - p.z)
			deep = maxf(deep, cover)
			if cover < 0.004:
				line[floori(p.x * 100.0)] = true
		var from := floori(_beside(hand - mid, ahead, out).x * 100.0) + 5
		var to := floori(_beside(nose - mid, ahead, out).x * 100.0) - 10
		var run := 0
		var longest := 0
		var till := 0
		for x in range(from, to + 1):
			run = 0 if line.has(x) else run + 1
			if run > longest:
				longest = run
				till = x
		expect(longest <= HIDDEN, "%s: from the side the rein %s is not seen for %d cm, ending %d cm behind the nose; it lies up to %.0f cm deep inside the horse" % [
			what, s[0], longest, to + 10 - till, deep * 100.0])


func t_ac4_reins():
	# The last number says when jump is pressed, in jump windows before (+) or after (-) the ideal moment; over 1 knocks
	# the rail down.
	for ride in [["horse", "canter", 0.0], ["horse", "trot", 1.4], ["horse", "canter", -1.4], ["pony", "canter", 0.0], ["pony", "trot", 1.4]]:
		if not await _mounted(ride[0]):
			return done()
		var horse := horse_body()
		var r := human_body(world.rider(), "the rider")
		if horse == null or r == null:
			return done()
		var front := _front(horse)
		var clean: bool = ride[2] == 0.0
		var bad := {}           # one message for each situation is enough
		var look := func(what: String):
			if bad.has(what):
				return
			var before := _problems.size()
			_check_reins(horse, r, front, what)
			if _problems.size() > before:
				bad[what] = true
				_problems.resize(before + 1)
		if clean:
			for gait in ["walk", "trot", "canter"]:
				set_gait(gait)
				await steps(0.35)
				for i in 4:
					await steps(0.12, 0.03)
					look.call("%s, %s" % [ride[0], gait])
		set_gait(ride[1])
		var who := "%s, %s" % [ride[0], "clean jump" if clean else "rail knocked down %s" % ("early" if ride[2] > 0.0 else "late")]
		var after := -1.0
		for i in 700:
			if after < 0.0 and float(core.ride_state()["takeoff_in"]) <= float(ride[2]) * core.jump_window("7-9"):
				core.ride_input("jump")
				after = 0.0
			await step(1.0 / 40.0)
			if after >= 0.0:
				after += 1.0 / 40.0
				if i % 4 == 0:
					look.call(who)
			if after > 1.6 and core.ride_state()["obstacles_cleared"] > 0:
				break
		expect_eq(core.ride_state()["obstacles_cleared"], 1, "%s: obstacles behind the horse" % who)
		expect_eq(core.ride_state()["faults"], 0 if clean else 1, "%s: faults" % who)
	return done()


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


# ---------------------------------------------------------------- AC-6

func _natural_blond(c: Color, what: String) -> void:
	var hue := c.h * 360.0
	expect(hue >= 29.5 and hue <= 50.5 and c.s <= 0.505 and c.v >= 0.595,
		"%s is #%s: hue %.0f°, saturation %.0f %%, brightness %.0f %%; a natural blond has 30-50°, at most 50 %% and at least 60 %%" % [
		what, c.to_html(false), hue, c.s * 100.0, c.v * 100.0])


## Every hair colour in a face picture: all fills except the skin (the big circle) and the dark drawing of the face.
func _hair_fills(gender: String, face: String) -> Array:
	var svg := FileAccess.get_file_as_string("res://assets/ui/faces/%s_%s.svg" % [gender, face])
	var skin: Color = _portrait(gender, face).get("skin", Color.BLACK)
	var out := []
	for m in RegEx.create_from_string("<(?:circle|path|ellipse|rect|polygon)[^>]*fill=\"(#[0-9a-fA-F]{6})\"").search_all(svg):
		var c := Color.html(m.get_string(1))
		if c != skin and c.v > 0.2 and not out.has(c):
			out.append(c)
	return out


func t_ac6():
	if not await fresh("5-6") or not offers(["rider"]):
		return done()
	var blond: Array = core.avatar_options()["faces"].filter(func(f): return f["hair"] == "blond").map(func(f): return f["id"])
	if not expect(not blond.is_empty(), "there is no blond face to choose"):
		return done()
	for face in blond:
		for gender in ["girl", "boy"]:
			var fills := _hair_fills(gender, face)
			expect(not fills.is_empty(), "%s %s: no hair colour (#rrggbb) found in the picture" % [gender, face])
			for c in fills:
				_natural_blond(c, "the hair on the picture of %s %s" % [gender, face])
			var id := await guest("Blond", {"gender": gender, "face": face})
			var b := human_body(world.player(), "the character")
			if b != null:
				_blond_model(b, "the character's hair (%s %s)" % [gender, face])
			if gender == "girl" and await start_ride("pony"):
				var r := human_body(world.rider(), "the rider")
				if r != null:
					_blond_model(r, "the rider's hair (%s %s)" % [gender, face])
			await remove_guest(id)
	return done()


func _blond_model(b: Body, what: String) -> void:
	var c = b.colour(_hair(b))
	if expect(c != null, "%s must be a StandardMaterial3D so its colour can be read" % what):
		_natural_blond(c, what)


# ---------------------------------------------------------------- AC-7

const USUAL := 3.0             # degrees of play around the usual seat
const SMOOTH := 5.0            # degrees the back may turn in 1/60 s (45° in 0.15 s)


## How far the line from the hips to the neck leans forward (towards the horse's head) from the vertical, in degrees.
func _lean(horse: Body, r: Body) -> float:
	var v := r.bone("Neck") - r.bone("Hips")
	return rad_to_deg(atan2(v.dot(horse.forward()), v.y))


func t_ac7():
	# off: when jump is pressed, in jump windows before (+) or after (-) the ideal moment; over 1 knocks the rail down.
	for ride in [["horse", "canter", "7-9", 0.0], ["horse", "trot", "7-9", 1.4], ["horse", "canter", "7-9", -1.4],
			["pony", "trot", "7-9", 0.0], ["pony", "canter", "7-9", 1.4], ["pony", "", "5-6", 0.0]]:
		if not await fresh(ride[2], ride[0]) or not offers(TACK + ["obstacles"]) or not await start_ride("pony"):
			return done()
		var who := "%s, %s, ages %s, %s" % [ride[0], ride[1] if ride[1] != "" else "own pace", ride[2],
			"clean jump" if ride[3] == 0.0 else "rail knocked down"]
		await _jump_seat(who, ride[1], float(ride[3]) * core.jump_window(ride[2]), 0 if ride[3] == 0.0 else 1)
		if has_problems():
			break
	return done()


func _jump_seat(who: String, gait: String, press: float, faults: int) -> void:
	var horse := horse_body()
	var r := human_body(world.rider(), "the rider")
	if horse == null or r == null:
		return
	if gait != "":
		set_gait(gait)
	await steps(0.6)
	var rail: Vector3 = Body.world_box(world.obstacles("pony")[0]["rails"][0]).get_center()
	var seat := _seat_triangles(r)
	var usual := []
	var last := _lean(horse, r)
	var pressed := false
	var before := -INF
	var over := -INF           # the lean with the horse's middle over the rail
	var landed := -1.0         # seconds since the first hoof was down behind the rail
	var flew := false
	for i in 900:
		if not pressed and float(core.ride_state()["takeoff_in"]) <= press:
			core.ride_input("jump")
			pressed = true
		await step()
		var lean := _lean(horse, r)
		if not pressed:
			usual.append(lean)
		expect(absf(lean - last) <= SMOOTH, "%s: the rider's back jerks by %.0f° in one frame" % [who, absf(lean - last)])
		last = lean
		var at := ((horse.bone("Back") + horse.bone("Torso3")) / 2.0 - rail).dot(horse.forward())
		if before < 0.0 and at >= 0.0:
			over = lean
			expect(over >= 20.0 and over <= 45.0, "%s: over the rail the rider leans %.0f° forward, 20-45° needed" % [who, over])
		before = at
		var low := INF
		for f in FEET:
			low = minf(low, horse.lowest(horse.group([FEET[f]])) - ground_under(horse.bone(FEET[f])))
		if low > 0.05 and landed < 0.0:
			flew = true
			if lean < -0.5 and not has_problems():
				fail("%s: the rider leans %.0f° back in the air, %.1f m from the rail" % [who, -lean, at])
			if i % 4 == 0:
				_check_seat(horse, r, seat, "%s, in the air" % who)
		elif flew and at > 0.0 and landed < 0.0:
			landed = 0.0
		if landed >= 0.0:
			landed += DT
			if landed >= 1.0:
				expect(lean >= usual.min() - USUAL and lean <= usual.max() + USUAL,
					"%s: %.1f s after landing the rider still leans %.0f°, usually %.0f to %.0f°" % [who, landed, lean, usual.min(), usual.max()])
			if landed >= 1.2:
				break
		if has_problems() and over > -INF:
			break
	if has_problems():
		return
	expect(flew and over > -INF and landed >= 1.0, "%s: the jump was not seen to its end" % who)
	expect_eq(core.ride_state()["faults"], faults, "%s: faults" % who)
