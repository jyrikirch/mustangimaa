extends "res://tests/acceptance/game/scene_suite.gd"
## FR-033: what the player sees at an obstacle: the horse flies over it, the rail stays or falls, a refusal stops in front.

const FINISH := {"pony": 58.0, "meadow": 112.0}


func define() -> void:
	test("FR-033 / AC-1: every obstacle has wooden posts and a red-and-white rail at the height of the course (±2 cm)", "t_ac1")
	test("FR-033 / AC-2: a clean jump lifts every hoof over the rail, wherever in the window it is pressed", "t_ac2")
	test("FR-033 / AC-2: the small players' slow horse also clears the high meadow obstacles", "t_ac2_meadow")
	test("FR-033 / AC-3: a jump outside the window knocks the rail down within a second, nobody falls, the next ride has all rails up", "t_ac3")
	test("FR-033 / AC-4: without a jump the horse stops visibly in front of the obstacle", "t_ac4")
	test("FR-033 / AC-5: the obstacle glows in the window for ages 3-9 only", "t_ac5")


func _box(o: Dictionary, which := 0) -> AABB:
	return Body.world_box(o["rails"][which])


func t_ac1():
	if not await fresh() or not offers(["obstacles"]):
		return done()
	for c in core.courses():
		var list: Array = world.obstacles(c["id"])
		if not expect_eq(list.size(), c["obstacles"], "%s: obstacles in the 3D view" % c["id"]):
			continue
		for i in list.size():
			var who := "%s obstacle %d" % [c["id"], i + 1]
			if not expect(list[i]["rails"].size() >= 1 and list[i]["posts"].size() >= 2, "%s needs rails and two posts" % who):
				continue
			for p in list[i]["posts"]:
				var parts := Body.drawn(p)
				expect(not parts.is_empty() and parts.all(func(g): return Body.materials_of(g).any(Body.textured)), "%s: a post without wood texture" % who)
			for r in list[i]["rails"]:
				_striped(r, who)
			var rail := _box(list[i])
			var want: float = float(c["heights_cm"][i]) / 100.0
			var got := rail.end.y - ground_under(rail.get_center())
			expect_near(got, want, 0.02, "%s: height of the rail's upper edge" % who)
			for k in list[i]["rails"].size():
				expect(_box(list[i], k).end.y <= rail.end.y + 0.001, "%s: rails[0] must be the top rail" % who)
			var between: Array = list[i]["posts"].map(func(p): return flat(Body.world_box(p).get_center()))
			expect(between.any(func(a): return between.any(func(b): return a.distance_to(b) > 2.0)), "%s: the posts stand too close together" % who)
	return done()


func _red(c: Color) -> bool:
	return c.r > 0.35 and c.g < 0.5 * c.r and c.b < 0.5 * c.r


func _white(c: Color) -> bool:
	return minf(c.r, minf(c.g, c.b)) > 0.6 and c.s < 0.25


## Stripes are separate pieces in red and white, or one piece with a striped picture.
func _striped(rail: Node3D, who: String) -> void:
	var red := 0
	var white := 0
	for g in Body.drawn(rail):
		for m in Body.materials_of(g):
			if m is BaseMaterial3D:
				red += int(_red(m.albedo_color))
				white += int(_white(m.albedo_color) and m.albedo_texture == null or _white(_mean(m)))
				if m.albedo_texture != null:
					var img: Image = m.albedo_texture.get_image()
					if img != null and not img.is_empty():
						img = img.duplicate()
						if img.is_compressed():
							img.decompress()
						img.resize(32, 32)
						var r := 0
						var w := 0
						for x in 32:
							for y in 32:
								r += int(_red(img.get_pixel(x, y) * m.albedo_color))
								w += int(_white(img.get_pixel(x, y) * m.albedo_color))
						if r > 200 and w > 200:
							red += 2
							white += 2
	expect(red >= 2 and white >= 2, "%s: the rail %s is not red-and-white striped (%d red, %d white parts)" % [who, rail.name, red, white])


func _mean(m) -> Color:
	var c = Body.material_colour(m)
	return c if c != null else Color.BLACK


## Rides on until the obstacle in front is `behind` metres behind the horse. press: when to press jump, in seconds before
## the ideal moment (negative = after it), or INF for never. look(state) is called after every frame.
func _over(course: String, press: float, behind: float, look: Callable) -> bool:
	var target: int = core.ride_state()["obstacles_cleared"]
	var pressed := false
	var passed := INF
	for i in 1500:
		var st: Dictionary = core.ride_state()
		if not st["on_course"]:
			return true
		steer(st)
		if not pressed and float(st["takeoff_in"]) <= press:
			core.ride_input("jump")
			pressed = true
		await step()
		look.call(st)
		var at: float = float(core.ride_state()["progress"]) * FINISH[course]
		if passed == INF and int(core.ride_state()["obstacles_cleared"]) > target:
			passed = at
		if at > passed + behind:
			return true
	fail("the horse did not pass the obstacle")
	return false


## Follows the hooves over one obstacle and checks them, the rail and the landing.
func _clean(course: String, index: int, press: float, who: String) -> void:
	var b := horse_body()
	var o: Dictionary = world.obstacles(course)[index]
	var rail := _box(o)
	var last := {}
	var crossed := {}
	var top := [0.0]
	var gait: String = core.ride_state()["gait"]
	var low_after := [INF]
	var before := b.bone("Torso").y
	await _over(course, press, 3.5, func(_st):
		top[0] = maxf(top[0], b.bone("Torso").y)
		for f in FEET:
			var p := b.bone(FEET[f])
			var now := [(p - rail.get_center()).dot(b.forward()), b.lowest(b.group([FEET[f]]))]
			if last.has(f) and last[f][0] < 0.0 and now[0] >= 0.0:
				var t: float = last[f][0] / (last[f][0] - now[0])
				crossed[f] = lerpf(last[f][1], now[1], t)
			last[f] = now
			if crossed.size() == 4 and last.values().all(func(x): return x[0] > 1.0):
				low_after[0] = minf(low_after[0], now[1] - ground_under(p)))
	for f in FEET:
		if expect(crossed.has(f), "%s: hoof %s never went over the obstacle" % [who, f]):
			expect(crossed[f] > rail.end.y, "%s: hoof %s goes %.0f cm under the top of the rail" % [who, f, (rail.end.y - crossed[f]) * 100.0])
	expect(top[0] > before + 0.12, "%s: the horse's body does not rise in the jump (%.2f m)" % [who, top[0] - before])
	expect(absf(low_after[0]) < 0.06, "%s: the horse does not land, its lowest hoof is %.2f m from the ground" % [who, low_after[0]])
	expect_eq(core.ride_state()["gait"], gait, "%s: gait after the jump" % who)
	expect(_box(o).get_center().distance_to(rail.get_center()) < 0.01, "%s: the rail moved in a clean jump" % who)


func t_ac2():
	for type in ["horse", "pony"]:
		for gait in (["canter", "trot"] if type == "horse" else ["trot"]):
			if not await fresh("7-9", type) or not offers(["obstacles"]) or not await start_ride("pony") or horse_body() == null:
				return done()
			set_gait(gait)
			_keep_gait = gait
			var w: float = core.jump_window("7-9")
			for i in 3:
				await _clean("pony", i, [w * 0.9, 0.0, -w * 0.9][i], "%s in %s, pressed %s" % [type, gait, ["early", "on time", "late"][i]])
				if has_problems():
					return done()
			expect_eq(core.ride_state()["faults"], 0, "faults in clean jumps")
	return done()


var _keep_gait := "canter"


func steer(st: Dictionary, _gait := "") -> void:
	super(st, _keep_gait)


func t_ac2_meadow():
	if not await fresh("5-6", "pony") or not offers(["obstacles"]) or not await start_ride("meadow") or horse_body() == null:
		return done()
	var w: float = core.jump_window("5-6")
	var press := [0.0, w * 0.9, -w * 0.9, 0.0, w * 0.9, -w * 0.9]
	for i in 6:
		await _clean("meadow", i, press[i], "meadow obstacle %d, pressed %.2f s off" % [i + 1, press[i]])
		if has_problems():
			break
	return done()


func t_ac3():
	for off in [1.0, -1.0]:
		if not await fresh() or not offers(["obstacles", "rider"]) or not await start_ride("pony") or horse_body() == null:
			return done()
		_keep_gait = "trot"
		set_gait("trot")
		var b := horse_body()
		var r := human_body(world.rider(), "the rider")
		var o: Dictionary = world.obstacles("pony")[0]
		var up := _box(o)
		var floor_y := ground_under(up.get_center())
		var w: float = core.jump_window("7-9")
		var press: float = off * (w + 0.15)
		var log_ := []
		var jumped := [0.0, b.bone("Torso").y]
		var passed := [INF]
		var t := [0.0]
		var fell := [""]
		await _over("pony", press, 5.0, func(st):
			t[0] += DT
			jumped[0] = maxf(jumped[0], b.bone("Torso").y)
			if passed[0] == INF and int(core.ride_state()["obstacles_cleared"]) > 0:
				passed[0] = t[0]
			log_.append([t[0], _box(o).get_center().y])
			if (b.bone_turn("Torso") * Vector3.UP).y < 0.5 or r != null and r.bone("Head").y < r.bone("Hips").y + 0.2:
				fell[0] = "the horse or the rider falls %.1f s into the ride" % t[0])
		var who := "pressed too %s" % ("early" if off > 0.0 else "late")
		expect_eq(core.ride_state()["faults"], 1, "%s: faults" % who)
		expect(fell[0] == "", "%s: %s" % [who, fell[0]])
		expect(jumped[0] > jumped[1] + 0.12, "%s: the horse does not jump" % who)
		var start: Array = log_.filter(func(e): return e[1] < up.get_center().y - 0.03)
		if expect(not start.is_empty(), "%s: the rail does not fall" % who):
			var down: Array = log_.filter(func(e): return e[1] < floor_y + 0.15)
			if expect(not down.is_empty(), "%s: the rail does not reach the ground" % who):
				expect(down[0][0] <= passed[0] + 1.0 + DT, "%s: the rail is down only %.1f s after the horse has passed" % [who, down[0][0] - passed[0]])
				expect(log_.filter(func(e): return e[0] >= start[0][0] and e[0] < down[0][0]).size() >= 3, "%s: the rail vanishes to the ground instead of falling" % who)
				expect(start[0][0] > passed[0] - 1.0, "%s: the rail falls before the horse is there" % who)
				expect(log_[-1][1] > floor_y - 0.05, "%s: the rail falls through the ground" % who)
		if has_problems():
			break
		if not await start_ride("pony"):
			break
		expect(_box(o).get_center().distance_to(up.get_center()) < 0.01, "the rail is not back in place for the next ride")
	return done()


func t_ac4():
	for age in ["7-9", "5-6"]:
		if not await fresh(age) or not offers(["obstacles"]) or not await start_ride("pony") or horse_body() == null:
			return done()
		_keep_gait = "canter"
		set_gait("canter")
		var b := horse_body()
		var rail := _box(world.obstacles("pony")[0])
		var still := 0
		var before: Vector3 = b.skeleton.global_transform.origin
		var refused := false
		for i in 900:
			steer(core.ride_state())
			await step()
			var now: Vector3 = b.skeleton.global_transform.origin
			if core.ride_state()["faults"] > 0:
				refused = true
			if refused and now.distance_to(before) > 1.0 or still >= 40 and refused and now.distance_to(before) > 0.05:
				break    # the horse has gone back for a new run
			still = still + 1 if now.distance_to(before) < 0.005 else 0
			for part in FEET.values() + ["FrontUpperLeg.L", "FrontUpperLeg.R"]:
				var ahead: float = (b.bone(part) - rail.get_center()).dot(b.forward())
				expect(ahead < 0.0, "ages %s: %s is %.2f m past the rail although the horse refused" % [age, part, ahead])
			before = now
			if has_problems() or refused and still >= 40:
				break
		expect(refused, "ages %s: no refusal without a jump" % age)
		expect(still >= 30, "ages %s: the horse does not visibly stand in front of the obstacle (%.1f s)" % [age, still * DT])
	return done()


## Light given off by an obstacle's rails: emission of their materials.
func _glow(o: Dictionary) -> float:
	var best := 0.0
	for r in o["rails"]:
		for g in Body.drawn(r):
			for m in Body.materials_of(g):
				if m is BaseMaterial3D and m.emission_enabled:
					best = maxf(best, m.emission.get_luminance() * m.emission_energy_multiplier)
	return best


func t_ac5():
	for age in ["5-6", "7-9", "13+"]:
		if not await fresh(age) or not offers(["obstacles"]) or not await start_ride("pony"):
			return done()
		_keep_gait = "trot"
		set_gait("trot")
		var w: float = core.jump_window(age)
		var list: Array = world.obstacles("pony")
		var lit := [0]
		await _over("pony", 0.0 if age == "13+" else -w * 0.9, 1.0, func(_st):
			var ti: float = core.ride_state()["takeoff_in"]
			var first: bool = core.ride_state()["obstacles_cleared"] == 0
			var glow := _glow(list[0])
			if age != "13+" and first and absf(ti) < w * 0.85:
				lit[0] += 1
				expect(glow >= 0.4, "ages %s: the obstacle does not glow in the window" % age)
			elif age == "13+" or not first or ti > w * 1.1:
				expect(glow < 0.05, "ages %s: the obstacle glows outside the window" % age)
			expect(_glow(list[1]) < 0.05 or not first, "ages %s: the next obstacle glows too early" % age))
		expect(age == "13+" or lit[0] > 10, "ages %s: the window was not seen" % age)
	return done()
