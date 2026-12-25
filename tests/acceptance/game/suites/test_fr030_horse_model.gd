extends "res://tests/acceptance/game/scene_suite.gd"
## FR-030: the pony and the horse are skeleton models whose legs move with the gait. Everything is measured on the
## skinned mesh and the bones of the running game, frame by frame.

const GAITS := ["walk", "trot", "canter"]
const HARSH := ["Death", "Attack", "HitReact", "HitRecieve", "Kick", "Punch"]


func define() -> void:
	test("FR-030 / AC-1: pony and horse are skinned models with head, mane, tail and four hoofed legs in every place, no plain shapes", "t_ac1")
	test("FR-030 / AC-2: walk, trot and canter each move all four legs in their own way, trot steps faster than walk", "t_ac2_gaits")
	test("FR-030 / AC-2: when the horse stops its legs stop and it breathes in the standing animation", "t_ac2_stop")
	test("FR-030 / AC-2: a horse led by hand walks with all four legs and stands when it arrives", "t_ac2_led")
	test("FR-030 / AC-3: in trot the diagonal legs lift together and the other pair half a stride later", "t_ac3")
	test("FR-030 / AC-4: gaits blend into each other within 0.1-0.5 s without a jerk", "t_ac4")
	test("FR-030 / AC-5: six clearly different coats on the model, black mane and tail for bay and dun, the same tone on the button", "t_ac5")
	test("FR-030 / AC-6: the pony is 70-80 % of the horse's height and has the same gaits", "t_ac6")
	test("FR-030 / AC-7: a feeding horse eats with its head on the ground", "t_ac7_eat")
	test("FR-030 / AC-7: a groomed horse lowers its head calmly", "t_ac7_content")
	test("FR-030 / AC-7: a thirsty horse turns its head towards the water", "t_ac7_signal")
	test("FR-030 / AC-7 and FR-006 / AC-5: a horse that is hungry, thirsty, tired or dirty turns its head, horse and pony", "t_ac7_needs")
	test("FR-030 / AC-7: a horse with tummy ache lies calmly on folded legs and gets up when well", "t_ac7_lie")
	test("FR-030 / AC-8: seen from above both hind legs of the lying horse and pony are folded against the body, at most 15 cm outside its side line and with no ground between", "t_ac8")


func t_ac1():
	if not await fresh() or not offers(["horse_node"]):
		return done()
	for place in PLACES + ["ride"]:
		if place == "ride":
			if not await start_ride("pony"):
				return done()
		elif not await with_horse_at(place):
			return done()
		var ids: Array = core.horses().map(func(h): return h["id"]) if place != "ride" else [core.selected_horse()]
		for id in ids:
			var b := horse_body(id)
			if b == null:
				return done()
			var who := "%s (%s)" % [horse_type(id), place]
			expect(b.vertex_count() >= 1500, "%s: the mesh has only %d vertices" % [who, b.vertex_count()])
			for part in {"head": ["Head"], "mane and neck": NECK, "tail": TAIL}:
				expect(b.group({"head": ["Head"], "mane and neck": NECK, "tail": TAIL}[part]).size() >= 20, "%s has no %s" % [who, part])
			for f in FEET:
				expect(b.group([FEET[f]]).size() >= 10, "%s has no hoof %s" % [who, f])
			for g in Body.drawn(world.horse_node(id)):
				if not _is_tack(g):
					expect(not Body.plain_shape(g), "%s: %s is a plain shape" % [who, g.name])
	return done()


func horse_type(id: String) -> String:
	for h in core.horses():
		if h["id"] == id:
			return h["type"]
	return ""


## Saddle, cloth and reins (and a rider that hangs below the horse) have their own tests.
func _is_tack(g: Node) -> bool:
	for n in ["saddle", "saddle_cloth", "helmet", "rider"]:
		if world.has_method(n):
			var t = world.call(n)
			if t is Node and (t == g or t.is_ancestor_of(g)):
				return true
	return world.has_method("reins") and world.reins().has(g)


func t_ac2_gaits():
	var rec := {}
	for g in GAITS:
		rec[g] = await gait_of("horse", g)
		if rec[g].size() < 40:
			expect(has_problems(), "%s: could not record the legs" % g)
			return done()
		for f in FEET:
			expect(span(track(rec[g], f, 2)) > 0.15, "%s: leg %s does not step forward and back" % [g, f])
			expect(span(track(rec[g], f, 1)) > 0.03, "%s: hoof %s never leaves the ground" % [g, f])
	for pair in [["walk", "trot"], ["trot", "canter"], ["walk", "canter"]]:
		var a: Array = rec[pair[0]]
		var far := 0.0
		for i in range(0, a.size(), 3):
			far = maxf(far, distance_to_gait(a[i], rec[pair[1]]))
		expect(far > 0.12, "%s and %s put the legs through the same positions (difference %.2f m)" % [pair[0], pair[1], far])
	var walk := stride(rec["walk"])
	var trot := stride(rec["trot"])
	expect(walk > 0.0 and trot > 0.0, "no whole stride seen (walk %.2f s, trot %.2f s)" % [walk, trot])
	expect(trot < walk * 0.95, "trot must step faster than walk: a stride takes %.2f s in trot and %.2f s in walk" % [trot, walk])
	return done()


func _standing(b: Body, what: String) -> void:
	var rec := []
	var bones := {}
	for i in 60:
		await step(1.0 / 30.0)
		rec.append(legs(b))
		for n in ["Head", "Neck2", "Torso", "Tail7"]:
			if not bones.has(n):
				bones[n] = []
			bones[n].append(b.bone(n))
	# The approved standing clip shifts one leg now and then; the horse still stands on the other three.
	var still := FEET.keys().filter(func(f): return range(3).all(func(axis): return span(track(rec, f, axis)) < 0.03))
	expect(still.size() >= 3, "%s: only the legs %s stand still" % [what, still])
	var alive := 0.0
	for n in bones:
		for p in bones[n]:
			alive = maxf(alive, p.distance_to(bones[n][0]))
	expect(alive > 0.002, "%s: the horse is frozen, the standing animation does not play" % what)


func t_ac2_stop():
	if not await fresh() or not await start_ride("pony"):
		return done()
	var b := horse_body()
	if b == null:
		return done()
	set_gait("trot")
	await steps(0.8)
	set_gait("halt")
	await steps(0.8)
	await _standing(b, "after stopping")
	return done()


func t_ac2_led():
	if not await fresh():
		return done()
	var b := horse_body()
	if b == null:
		return done()
	core.lead_horse_to("paddock")
	await steps(1.5, 0.05)
	var rec := []
	var from: Vector3 = b.skeleton.global_transform.origin
	for i in 60:
		if core.travel_state().is_empty():
			break
		await step(1.0 / 30.0)
		rec.append(legs(b))
	expect(from.distance_to(b.skeleton.global_transform.origin) > 0.5, "the led horse does not move")
	for f in FEET:
		expect(rec.size() > 20 and span(track(rec, f, 2)) > 0.15, "leg %s of the led horse does not step" % f)
	_until_location("paddock")
	await steps(1.0)
	await _standing(b, "led horse after arriving")
	return done()


func t_ac3():
	var rec: Array = await gait_of("horse", "trot")
	var t := stride(rec) if not rec.is_empty() else 0.0
	if not expect(t > 0.3 and t < 1.0, "a trot stride should take 0.3-1.0 s, measured %.2f s" % t):
		return done()
	var l := {}
	for f in FEET:
		l[f] = lifts(rec, f)
		expect(l[f].size() >= 2, "hoof %s lifted %d times" % [f, l[f].size()])
	if has_problems():
		return done()
	for c in [["FL", "HR", 0.0, 0.10], ["FR", "HL", 0.0, 0.10], ["FL", "FR", 0.5, 0.10], ["HR", "HL", 0.5, 0.10]]:
		for at in l[c[0]]:
			# Phase of the nearest lift of the other hoof, in strides, 0 = together, 0.5 = opposite.
			var best := INF
			for other in l[c[1]]:
				best = minf(best, absf(other - at))
			var phase: float = best / t
			if phase > 0.7:
				continue    # its partner lift is outside the recording
			expect(absf(phase - c[2]) <= c[3] + 0.01, "%s and %s lift %.0f %% of a stride apart, expected %.0f ± 10 %%" % [
				c[0], c[1], phase * 100.0, c[2] * 100.0])
	return done()


func t_ac4():
	var steady := {}
	for g in GAITS:
		steady[g] = await gait_of("horse", g)
		if steady[g].size() < 20:
			expect(has_problems(), "%s: could not record the legs" % g)
			return done()
	if not await fresh() or not await start_ride("pony"):
		return done()
	var b := horse_body()
	if b == null:
		return done()
	var fastest := {"halt": 0.0}
	for g in GAITS:
		fastest[g] = 0.0
		for i in steady[g].size() - 1:
			fastest[g] = maxf(fastest[g], legs_distance(steady[g][i], steady[g][i + 1]))
	var before := "halt"
	for g in GAITS:
		var from := legs(b)
		set_gait(g)
		var rec: Array = await record_legs(b, 0.55)
		# A 0.1 s blend covers a sixth of the way in each 1/60 s step; a hard cut covers all of it at once.
		var way := 0.0
		for i in range(1, 7):
			way = maxf(way, legs_distance(from, rec[i]))
		for i in 6:
			var jump := legs_distance(rec[i], rec[i + 1])
			expect(jump <= 1.3 * maxf(fastest[before], fastest[g]) + 0.3 * way + 0.01,
				"%s to %s: the legs jump %.2f m in one frame" % [before, g, jump])
		var left := minf(distance_to_gait(rec[rec.size() - 1], steady[g]), distance_to_gait(rec[rec.size() - 2], steady[g]))
		expect(left < 0.10, "%s to %s: 0.5 s later the legs are still %.2f m away from the %s" % [before, g, left, g])
		if g != "canter":
			await steps(0.4)
		before = g
	return done()


func t_ac5():
	if not await fresh():
		return done()
	var id: String = core.selected_horse()
	var body := {}
	for coat in COATS:
		core.set_coat(id, coat)
		await steps(0.1, 0.05)
		var b := horse_body(id)
		if b == null:
			return done()
		var barrel := b.main_surface(b.group(BARREL))
		var c = b.colour(barrel)
		if not expect(c != null, "the coat must be a StandardMaterial3D (or ORMMaterial3D) so its colour can be read"):
			return done()
		body[coat] = c
		if coat in ["bay", "dun"]:
			for hair in {"tail": TAIL, "mane": NECK}:
				var s := b.main_surface(b.group({"tail": TAIL, "mane": NECK}[hair]), [barrel])
				var h = b.colour(s)
				expect(h != null and Body.lab(h).x <= 20.0, "%s: the %s must be black, it is %s" % [coat, hair, h])
	for i in COATS.size():
		for k in range(i + 1, COATS.size()):
			var d := Body.delta_e(body[COATS[i]], body[COATS[k]])
			expect(d >= 10.0, "%s and %s look alike: ΔE %.1f, at least 10 needed" % [COATS[i], COATS[k], d])
	core.set_coat(id, "bay")
	await _swatches(body)
	return done()


## The colour choice is on the naming form of a new player's horse.
func _swatches(body: Dictionary) -> void:
	core.pause()
	core.pause_select("switch_player")
	await step(0.1)
	core.begin_new_profile()
	var id := create(core, "Värv", "5-6", {"read_aloud": false})
	for i in 3:
		await step(0.05)
	for coat in COATS:
		var label: String = core.text(core.coat_colors().filter(func(c): return c["id"] == coat)[0]["name_key"])
		var hit := ui.find_children("*", "Button", true, false).filter(func(x): return x.text == label and x.is_visible_in_tree())
		if not expect(hit.size() == 1 and hit[0].icon != null, "no colour button with a sample for %s" % coat):
			continue
		var img: Image = hit[0].icon.get_image()
		var c := img.get_pixel(img.get_width() / 2, img.get_height() / 2)
		var nearest := ""
		for other in COATS:
			if nearest == "" or Body.delta_e(c, body[other]) < Body.delta_e(c, body[nearest]):
				nearest = other
		expect(nearest == coat and Body.delta_e(c, body[coat]) <= 20.0, "%s: the sample on the button (%s) is not the tone of the model (%s)" % [
			coat, c.to_html(false), body[coat].to_html(false)])
	open_settings(core)
	core.request_delete_profile(id)
	core.confirm_delete()
	await step(0.1)


func t_ac6():
	if not await fresh():
		return done()
	var h := {}
	for x in core.horses():
		var b := horse_body(x["id"])
		if b == null:
			return done()
		h[x["type"]] = 0.0
		for i in 20:
			await step(0.05)
			h[x["type"]] += (b.bone("Torso3").y - ground_under(b.bone("Torso3"))) / 20.0
	var ratio: float = h["pony"] / h["horse"]
	expect(ratio >= 0.70 and ratio <= 0.80, "the pony's withers are at %.0f %% of the horse's, expected 70-80 %%" % (ratio * 100.0))
	var walk := stride(await gait_of("pony", "walk"))
	var trot := stride(await gait_of("pony", "trot"))
	var canter: Array = await gait_of("pony", "canter")
	expect(walk > 0.0 and trot > 0.0 and trot < walk * 0.95, "the pony has no own walk and trot (strides %.2f s and %.2f s)" % [walk, trot])
	for f in FEET:
		expect(not canter.is_empty() and span(track(canter, f, 2)) > 0.12, "the pony's leg %s does not move in canter" % f)
	return done()


func _head_height(b: Body) -> float:
	return b.bone("Head").y - ground_under(b.bone("Head"))


func _usual_head(b: Body) -> float:
	var y := 0.0
	for i in 20:
		await step(0.05)
		y = maxf(y, _head_height(b))
	return y


func t_ac7_eat():
	if not await fresh():
		return done()
	var b := horse_body()
	if b == null:
		return done()
	var usual := await _usual_head(b)
	core.debug_set_bar(core.selected_horse(), "food", 30.0)
	expect(core.feed("hay"), "hay refused")
	var low := 0
	for i in 160:
		await step(0.05)
		if _head_height(b) < 0.5 * usual:
			low += 1
	expect(low >= 20, "the horse does not eat with its head down for at least 1 s in the 8 s after getting hay (%.1f s)" % (low * 0.05))
	return done()


func t_ac7_content():
	if not await fresh():
		return done()
	var b := horse_body()
	if b == null:
		return done()
	var usual := await _usual_head(b)
	expect(core.begin_care("brush"), "brushing refused")
	for i in 300:
		if core.care_stroke(true) >= 1.0:
			break
		tick(0.02)
	var calm := 0
	for i in 100:
		await step(0.05)
		var h := _head_height(b) / usual
		if h < 0.93 and h > 0.4:
			calm += 1
	expect(calm >= 10, "after brushing the horse does not hold its head low for at least half a second (%.1f s)" % (calm * 0.05))
	return done()


func t_ac7_signal():
	if not await fresh() or not offers(["scenery"]):
		return done()
	var b := horse_body()
	if b == null:
		return done()
	var water := things("water")
	if not expect(not water.is_empty(), "there is no drinking place (scenery \"water\")"):
		return done()
	var o := b.bone("Torso3")
	water.sort_custom(func(x, y): return x["transform"].origin.distance_to(o) < y["transform"].origin.distance_to(o))
	var target: Vector3 = water[0]["transform"].origin
	var before := INF
	for i in 20:
		await step(0.05)
		before = minf(before, _look_angle(b, target))
	core.debug_set_bar(core.selected_horse(), "water", 10.0)
	var after := INF
	for i in 160:
		await step(0.05)
		after = minf(after, _look_angle(b, target))
	expect(after <= 30.0 or after <= before - 15.0, "a thirsty horse does not turn its head to the water: %.0f° away before, %.0f° after" % [before, after])
	return done()


func t_ac7_needs():
	for type in ["horse", "pony"]:
		if not await fresh("7-9", type):
			return done()
		var b := horse_body()
		if b == null:
			return done()
		for bar in ["food", "water", "energy", "clean"]:
			refill(core)
			await steps(7.0, 0.1)      # looks ahead again
			var ahead := b.bone_transform("Head").basis.y
			core.debug_set_bar(core.selected_horse(), bar, 10.0)
			var most := 0.0
			for i in 160:
				await step(0.05)
				most = maxf(most, absf(rad_to_deg(flat(b.bone_transform("Head").basis.y).angle_to(flat(ahead)))))
			expect(most >= 15.0, "%s, low %s: the head turns by only %.0f°" % [type, bar, most])
		refill(core)
	return done()


## The head bone points to the nose.
func _look_angle(b: Body, target: Vector3) -> float:
	return angle_to(b.bone("Head"), b.bone_transform("Head").basis.y, target)


func t_ac7_lie():
	if not await fresh():
		return done()
	var b := horse_body()
	if b == null:
		return done()
	var stand := b.bone("Torso").y - ground_under(b.bone("Torso"))
	for i in 4:
		core.feed("carrot")
	if not expect(core.horse_status()["colic"], "no tummy ache after four treats"):
		return done()
	await steps(5.0, 0.05)
	for i in 20:
		await step(0.1)
		var y := b.bone("Torso").y - ground_under(b.bone("Torso"))
		if not expect(y < 0.6 * stand, "the horse does not lie down: its back is at %.2f m, standing %.2f m" % [y, stand]):
			break
		var belly := b.lowest(b.group(["Torso", "Torso2", "Back"])) - ground_under(b.bone("Torso"))
		expect(belly > -0.06 and belly < 0.15, "the belly is %.2f m from the ground" % belly)
		expect((b.bone_turn("Torso") * Vector3.UP).y > 0.8, "the horse lies on its side instead of on folded legs")
		var l := legs(b)
		for f in FEET:
			expect(l[f].y > -0.06 and l[f].y < 0.4, "hoof %s is at height %.2f m" % [f, l[f].y])
			expect(absf(l[f].x) < 0.6 and absf(l[f].z) < 1.1, "leg %s is not under the body: %s" % [f, l[f]])
		if has_problems():
			break
	for ap in world.find_children("*", "AnimationPlayer", true, false):
		expect(not HARSH.any(func(h): return ap.current_animation.contains(h)), "a harsh animation plays: %s" % ap.current_animation)
	_pass_time(200.0)
	refill(core)
	await steps(4.0, 0.05)
	expect(b.bone("Torso").y - ground_under(b.bone("Torso")) > 0.9 * stand, "the horse does not get up when it is well again")
	return done()


# ---------------------------------------------------------------- AC-8, seen from straight above

const TRUNK := ["Back", "Torso", "Torso2", "Torso3"]
## The hind leg from the haunch to the hoof. All of it counts, not only the three joints the requirement names.
const HIND := ["BackLeg.", "BackUpperLeg.", "BackLowerLeg.", "IKBackLeg.", "FFB."]
const JOINTS := {"BackUpperLeg.": "knee", "BackLowerLeg.": "hock", "FFB.": "hoof"}
const CELL := 0.01             # m, one cell of the drawing from above
const OUTSIDE := 0.15          # m, the most a hind leg may stand out over the body's side line
const FOLDED := 0.75           # hip to hoof, compared with the standing horse


func t_ac8():
	for type in ["horse", "pony"]:
		if not await fresh("7-9", type):
			return done()
		var b := horse_body()
		if b == null:
			return done()
		var long := {}
		for s in ["L", "R"]:
			long[s] = b.bone("BackLeg." + s).distance_to(b.bone("FFB." + s))
		for i in 4:
			core.feed("carrot")
		if not expect(core.horse_status()["colic"], "no tummy ache after four treats"):
			return done()
		await steps(5.0, 0.05)
		for i in 3:
			await steps(0.5, 0.1)
			_from_above(b, "%s, %.1f s after it lay down" % [type, 5.5 + 0.5 * i])
			for s in ["L", "R"]:
				var now := b.bone("BackLeg." + s).distance_to(b.bone("FFB." + s))
				expect(now <= FOLDED * long[s], "%s: hind leg %s is not folded, it reaches %.0f %% of its standing length" % [type, s, 100.0 * now / long[s]])
			if has_problems():
				break
		_pass_time(200.0)
	return done()


## Draws the trunk, the hind legs and the whole horse as seen from straight above: x to its left, y forward.
func _from_above(b: Body, who: String) -> void:
	var o := b.skeleton.global_transform.origin
	var part := {}       # vertex number -> "trunk", "L", "R" or "" (anything else)
	for v in b.group(TRUNK):
		part[v[3]] = "trunk"
	for s in ["L", "R"]:
		for v in b.group(HIND.map(func(n): return n + s)):
			part[v[3]] = s
	for v in b.group(["Tail1", "Tail2", "Tail3", "Tail4", "Tail5", "Tail6", "Tail7"]):
		part[v[3]] = "tail"
	var trunk := PackedVector2Array()
	var leg := {"L": {}, "R": {}}
	var horse := {}
	for f in b.surfaces:
		var at := {}
		for v in f["verts"]:
			var p := b.point(v) - o
			at[v[3]] = Vector2(p.dot(b.left()), p.dot(b.forward()))
		for i in range(0, f["tris"].size(), 3):
			var c: Array = range(3).map(func(k): return f["verts"][f["tris"][i + k]][3])
			var kinds: Array = c.map(func(n): return part.get(n, ""))
			if kinds.has("tail"):
				continue      # a tail lying over the gap would only hide it
			var t: Array = c.map(func(n): return at[n])
			_fill(horse, t)
			for k in 3:
				if kinds[k] == "trunk":
					trunk.append(t[k])
			for s in leg:
				if kinds.all(func(k): return k == s):
					_fill(leg[s], t)
	# The body's side line: the outline around the trunk. At the croup few points belong to the trunk alone, so the line
	# runs straight between them. The haunches of the standing horse are then 12 cm outside it, so 15 cm is a tight fold.
	var outline := Geometry2D.convex_hull(trunk)
	var line := {}        # row -> [right side line, left side line] of the trunk, in cells
	for i in outline.size() - 1:
		var p := outline[i] / CELL
		var q := outline[i + 1] / CELL
		for y in range(ceili(minf(p.y, q.y)), floori(maxf(p.y, q.y)) + 1):
			var x := lerpf(p.x, q.x, (y - p.y) / (q.y - p.y)) if absf(q.y - p.y) > 0.001 else p.x
			var e: Array = line.get(y, [x, x])
			line[y] = [minf(e[0], x), maxf(e[1], x)]
	if not expect(line.size() > 50 and leg.values().all(func(l): return l.size() > 200), "%s: the body or a hind leg cannot be seen from above" % who):
		return
	for s in leg:
		var side := 1 if s == "L" else -1
		var worst := 0.0
		var hole := 0
		var ends := {}
		for c in leg[s]:
			ends[c.y] = maxi(ends.get(c.y, -9999), c.x * side)
		for y in ends:
			var row: int = clampi(y, line.keys().min(), line.keys().max())
			var edge: float = line[row][1] if side > 0 else -line[row][0]
			worst = maxf(worst, (ends[y] - edge) * CELL)
			if line.has(y):
				hole = maxi(hole, range(0, ends[y]).filter(func(x): return not horse.has(Vector2i(x * side, y))).size())
		var joints := []
		for j in JOINTS:
			var p := b.bone(j + s) - o
			joints.append("%s %.2f m" % [JOINTS[j], p.dot(b.left()) * side])
		expect(worst <= OUTSIDE + 0.005, "%s: hind leg %s stands %.0f cm outside the body's side line, at most 15 cm allowed (from the middle of the back: %s)" % [
			who, s, worst * 100.0, ", ".join(PackedStringArray(joints))])
		expect(hole * CELL <= 0.02, "%s: %d cm of ground show between the body and hind leg %s" % [who, hole, s])


## Marks the cells of a triangle.
func _fill(cells: Dictionary, t: Array) -> void:
	var lo: Vector2 = t[0].min(t[1]).min(t[2])
	var hi: Vector2 = t[0].max(t[1]).max(t[2])
	for y in range(floori(lo.y / CELL), floori(hi.y / CELL) + 1):
		for x in range(floori(lo.x / CELL), floori(hi.x / CELL) + 1):
			var c := Vector2i(x, y)
			if not cells.has(c) and Geometry2D.point_is_inside_triangle((Vector2(c) + Vector2(0.5, 0.5)) * CELL, t[0], t[1], t[2]):
				cells[c] = true
