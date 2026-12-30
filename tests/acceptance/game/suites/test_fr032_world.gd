extends "res://tests/acceptance/game/scene_suite.gd"
## FR-032: the stable, paddock, arena and meadow look like the approved sample and can be walked and ridden through.

const SOLID := ["building", "stall_box", "water", "fence", "gate", "tree_birch", "tree_broadleaf", "tree_conifer", "bush",
	"rock", "start", "finish"]
const TREES := ["tree_birch", "tree_broadleaf", "tree_conifer"]
const TOUCH := 0.05          # m, AC-6
const EAVES := 1.2           # m, a roof may reach this far over the walls


func define() -> void:
	test("FR-032 / AC-1: stable, two stalls, water, fences, gates, trees, bushes, rocks and course marks are models, nothing is a plain shape", "t_ac1")
	test("FR-032 / AC-2: grass and sand are textured ground, with grass tufts and flowers on the grass", "t_ac2")
	test("FR-032 / AC-3: birch, another broadleaf and conifer trees are near every place", "t_ac3")
	test("FR-032 / AC-4: a sky with a cloud picture, one sun, and shadows of horse, rider, character, buildings and obstacles", "t_ac4")
	test("FR-032 / AC-5: visible buildings, fences and tree trunks stop the character", "t_ac5_solid")
	test("FR-032 / AC-5: there are no invisible obstacles on open ground", "t_ac5_invisible")
	test("FR-032 / AC-5: every Where shall we go path and both courses are clear", "t_ac5_paths")
	test("FR-032 / AC-6: feet and hooves touch the ground within 5 cm everywhere", "t_ac6")
	test("FR-032 / AC-7: the camera is never inside a model or under the ground, on foot and on both courses", "t_ac7")


func _ready_world() -> bool:
	return await fresh() and offers(["scenery", "ground_height", "debug_place_player"])


func t_ac1():
	if not await _ready_world():
		return done()
	var least_of := {"building": 1, "stall_box": 2, "water": 1, "fence": 8, "gate": 2, "tree_birch": 3, "tree_broadleaf": 3,
		"tree_conifer": 3, "bush": 3, "rock": 3, "start": 2, "finish": 2}
	for kind in least_of:
		var least: int = least_of[kind]
		var list := things(kind)
		expect(list.size() >= least, "scenery %s: %d found, at least %d expected" % [kind, list.size(), least])
		for n in thing_nodes(kind):
			var parts := Body.drawn(n)
			expect(not parts.is_empty(), "scenery %s: %s draws nothing" % [kind, n.name])
			for g in parts:
				expect(not Body.plain_shape(g), "scenery %s: %s is a plain shape" % [kind, g.name])
	_instances_are_true()
	# Both horses stand at a stall of their own.
	var boxes := things("stall_box")
	var used := {}
	for h in core.horses():
		var at: Vector3 = world.horse_node(h["id"]).global_position if world.has_method("horse_node") else Vector3.INF
		for i in boxes.size():
			if footprint(thing_box(boxes[i])).grow(1.0).has_point(flat(at)) and not used.has(i):
				used[i] = true
				break
	expect(used.size() == 2, "the pony and the horse do not each stand at a stall of their own")
	# Nothing else in the world is a plain shape either, in any place.
	for place in ["stall", "meadow"]:
		if place == "meadow":
			core.travel_to(place)
			_until_location(place)
			await steps(0.2, 0.1)
		var helmet = world.helmet() if world.has_method("helmet") else null
		var plain := Body.drawn(world).filter(func(g): return Body.plain_shape(g) and not (helmet is Node and (helmet == g or helmet.is_ancestor_of(g))))
		expect(plain.is_empty(), "%s: %d plain shapes are visible, e.g. %s" % [place, plain.size(),
			plain.slice(0, 5).map(func(g): return "%s (%s)" % [g.name, Body.mesh_of(g).get_class() if Body.mesh_of(g) != null else g.get_class()])])
	return done()


## scenery() lists every copy of a MultiMesh; with a display the listed positions are compared with the drawn ones.
func _instances_are_true() -> void:
	var listed := {}
	for kind in TREES + ["bush", "rock", "grass", "flower"]:
		for t in things(kind):
			if t["node"] is MultiMeshInstance3D:
				if not listed.has(t["node"]):
					listed[t["node"]] = []
				listed[t["node"]].append(t["transform"])
	for n in listed:
		var mm: MultiMesh = n.multimesh
		var shown: int = mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
		expect_eq(listed[n].size(), shown, "scenery() lists other copies than %s draws" % n.name)
		if DisplayServer.get_name() != "headless" and listed[n].size() == shown:
			for i in range(0, shown, maxi(1, shown / 5)):
				var p: Vector3 = (n.global_transform * mm.get_instance_transform(i)).origin
				expect(listed[n].any(func(x): return x.origin.distance_to(p) < 0.5), "%s draws a copy at %s that scenery() does not list" % [n.name, p])


func t_ac2():
	if not await _ready_world():
		return done()
	var grounds := thing_nodes("ground")
	expect(not grounds.is_empty(), "scenery \"ground\" is empty")
	var pictures := []
	for n in grounds:
		for g in Body.drawn(n):
			for m in Body.materials_of(g):
				expect(Body.textured(m), "the ground %s has one flat colour" % g.name)
				pictures.append_array(_pictures(m))
	var grass := false
	var sand := false
	for c in pictures:
		grass = grass or (c.g > c.r * 1.05 and c.g > c.b * 1.3)
		sand = sand or (c.r > c.g and c.g > c.b and c.get_luminance() > 0.25)
	expect(grass, "no ground texture is green like grass (mean colours %s)" % [pictures])
	expect(sand, "no ground texture is like sand (mean colours %s)" % [pictures])
	for place in ["paddock", "meadow"]:
		core.travel_to(place)
		_until_location(place)
		await steps(0.2, 0.1)
		var at := flat(world.player().global_position)
		for kind in ["grass", "flower"]:
			var near := things(kind).filter(func(t): return flat(t["transform"].origin).distance_to(at) < 25.0)
			expect(near.size() >= (30 if kind == "grass" else 5), "%s: only %d of %s within 25 m" % [place, near.size(), kind])
	return done()


## Mean colours of the pictures in a material.
func _pictures(m) -> Array:
	var tex := []
	if m is BaseMaterial3D:
		tex.append(m.albedo_texture)
	elif m is ShaderMaterial:
		for u in m.shader.get_shader_uniform_list():
			if u["type"] == TYPE_OBJECT:
				tex.append(m.get_shader_parameter(u["name"]))
	var out := []
	for t in tex:
		if not (t is Texture2D):
			continue
		var img: Image = t.get_image()
		if img == null or img.is_empty():
			continue
		img = img.duplicate()
		if img.is_compressed():
			img.decompress()
		img.resize(1, 1, Image.INTERPOLATE_LANCZOS)
		out.append(img.get_pixel(0, 0))
	return out


func t_ac3():
	if not await _ready_world():
		return done()
	var meshes := {}
	for kind in TREES:
		for n in thing_nodes(kind):
			for g in Body.drawn(n):
				var m := Body.mesh_of(g)
				expect(not meshes.has(m) or meshes[m] == kind, "%s and %s are the same tree model" % [kind, meshes.get(m, "")])
				meshes[m] = kind
	for place in PLACES:
		core.travel_to(place)
		_until_location(place)
		await steps(0.2, 0.1)
		var eye: Vector3 = world.camera().global_position
		for kind in TREES:
			var seen := things(kind).filter(func(t): return _drawn_from(t, eye) and thing_box(t).size.y > 2.0)
			expect(not seen.is_empty(), "%s: no %s can be seen within 90 m" % [place, kind])
	return done()


func _drawn_from(t: Dictionary, eye: Vector3) -> bool:
	var d: float = t["transform"].origin.distance_to(eye)
	for g in Body.drawn(t["node"]):
		if g.visibility_range_end > 0.0 and d > g.visibility_range_end + 5.0:
			continue
		if d > g.visibility_range_begin - 5.0:
			return d < 90.0
	return false


func t_ac4():
	if not await _ready_world() or not offers(["horse_node", "rider", "obstacles"]):
		return done()
	var envs := in_world("WorldEnvironment")
	if expect(envs.size() == 1 and envs[0].environment != null, "one WorldEnvironment expected"):
		var e: Environment = envs[0].environment
		var m = e.sky.sky_material if e.sky != null else null
		expect(e.background_mode == Environment.BG_SKY and m != null, "the background is not a sky")
		var picture: bool = m is ShaderMaterial and Body.textured(m) or m is PanoramaSkyMaterial and m.panorama != null \
			or m is ProceduralSkyMaterial and m.sky_cover != null
		expect(picture, "the sky has no picture of clouds")
	var suns := in_world("DirectionalLight3D").filter(func(l): return l.is_visible_in_tree() and l.light_energy > 0.0)
	if expect(suns.size() == 1, "one sun expected, found %d" % suns.size()):
		expect(suns[0].global_basis.z.y > 0.2, "the sun does not shine from above")
		expect(suns[0].shadow_enabled, "the sun casts no shadows")
	await with_horse_at("arena")
	var casts := {"character": world.player(), "horse": world.horse_node(core.selected_horse())}
	for n in thing_nodes("building"):
		casts["building " + n.name] = n
	for o in world.obstacles("pony"):
		for r in o["rails"] + o["posts"]:
			casts["obstacle " + r.name] = r
	for what in casts:
		_casts(what, casts[what])
	if not await start_ride("pony"):
		return done()
	_casts("rider", world.rider())
	await steps(2.0, 0.1)
	var eye: float = world.camera().global_position.distance_to(world.rider().global_position)
	if suns.size() == 1:
		expect(suns[0].directional_shadow_max_distance > eye + 3.0, "shadows end before the horse")
	return done()


func _casts(what: String, node: Node) -> void:
	var on := Body.drawn(node).filter(func(g): return g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	expect(not on.is_empty(), "the %s casts no shadow" % what)


# ---------------------------------------------------------------- AC-5

func _walk(dir: Vector2, seconds: float, watch := Callable()) -> Vector2:
	var dt := 0.05 if watch.is_valid() else 0.1
	for i in roundi(seconds / dt):
		world.walk(core, dir, dt)
		world.show_state(core, 0.0)
		if watch.is_valid():
			watch.call(flat(world.player().global_position))
	return flat(world.player().global_position)


func _put(p: Vector2) -> Vector2:
	world.debug_place_player(p)
	world.show_state(core, 0.0)
	return flat(world.player().global_position)


func t_ac5_solid():
	if not await _ready_world():
		return done()
	core.travel_to("paddock")
	_until_location("paddock")
	var tried := 0
	for t in things("building"):
		var walls := footprint(thing_box(t))
		var mid := walls.get_center()
		for side in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var from: Vector2 = mid + side * (walls.size / 2.0 + Vector2(2, 2))
			if _put(from).distance_to(from) > 0.1:
				continue
			tried += 1
			var end := _walk(-side, walls.size.length() / 5.0 + 1.0)
			var deep: float = (end - mid).dot(side)
			expect(deep > 0.3 * absf((walls.size / 2.0).dot(side)), "walked into the building at %s from side %s" % [mid, side])
	expect(tried >= 2, "no building could be approached")
	tried = 0
	for t in things("fence"):
		var box := footprint(thing_box(t))
		var across := Vector2(0, 1) if box.size.x > box.size.y else Vector2(1, 0)
		if maxf(box.size.x, box.size.y) < 1.5 or minf(box.size.x, box.size.y) > 1.2:
			continue    # a corner piece or a slanting one
		for s in [1.0, -1.0]:
			var from: Vector2 = box.get_center() + across * s * 1.5
			if _put(from).distance_to(from) > 0.1:
				continue
			tried += 1
			var end := _walk(-across * s, 1.0)
			expect((end - box.get_center()).dot(across * s) > 0.0, "walked through the fence at %s" % box.get_center())
	expect(tried >= 16, "only %d approaches to fences could be tried" % tried)
	tried = 0
	for kind in TREES:
		for t in things(kind):
			var trunk := flat(t["transform"].origin)
			var from := trunk + Vector2(0, 2.0)
			if tried >= 40 or _put(from).distance_to(from) > 0.1:
				continue
			tried += 1
			var near := [INF]
			_walk(Vector2(0, -1), 1.0, func(p): near[0] = minf(near[0], p.distance_to(trunk)))
			expect(near[0] > 0.15, "walked through the trunk of a %s at %s" % [kind, trunk])
	expect(tried >= 5, "only %d tree trunks could be approached" % tried)
	return done()


## Ground boxes of everything that may stop the character.
func _solid_boxes() -> Array:
	var out := []
	for kind in SOLID:
		for t in things(kind):
			if kind in TREES:
				var trunk := flat(t["transform"].origin)
				out.append(Rect2(trunk - Vector2(0.6, 0.6), Vector2(1.2, 1.2)))
			else:
				out.append(footprint(thing_box(t)))
	for c in core.courses():
		for o in world.obstacles(c["id"]):
			for r in o["rails"] + o["posts"]:
				out.append(footprint(Body.world_box(r)))
	for h in core.horses():
		out.append(Rect2(flat(world.horse_node(h["id"]).global_position) - Vector2(1.6, 1.6), Vector2(3.2, 3.2)))
	return out


func t_ac5_invisible():
	if not await _ready_world() or not offers(["horse_node", "obstacles"]):
		return done()
	var spots := {}
	for place in PLACES:
		core.travel_to(place)
		_until_location(place)
		spots[place] = flat(world.player().global_position)
	var solid := _solid_boxes()
	var tried := 0
	for place in PLACES:
		for ix in range(-6, 7):
			for iz in range(-6, 7):
				var p: Vector2 = spots[place] + Vector2(ix, iz) * 2.5
				var ok := _put(p).distance_to(p) < 0.1
				var dir: Vector2 = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN][(ix + iz + 24) % 4]
				if ok:
					var end := _walk(dir, 0.4)
					ok = (end - p).dot(dir) > 0.5
				tried += 1
				if ok or solid.any(func(b): return b.grow(1.2).intersects(Rect2(p, Vector2.ZERO).expand(p + dir * 2.0))):
					continue
				expect(false, "something invisible stops the character at %s (near the %s)" % [p, place])
				if _problems.size() > 5:
					return done()
	expect(tried > 500, "only %d spots tried" % tried)
	return done()


## True when p is inside something solid (roofs may hang over a path).
func _inside(p: Vector2, solid: Array) -> bool:
	return solid.any(func(b): return b.has_point(p))


func _walls() -> Array:
	var out := []
	for t in things("building"):
		out.append(footprint(thing_box(t)).grow(-EAVES))
	for t in things("fence"):
		var b := footprint(thing_box(t))
		if minf(b.size.x, b.size.y) < 0.8:
			out.append(b)
	for kind in TREES:
		for t in things(kind):
			out.append(Rect2(flat(t["transform"].origin) - Vector2(0.15, 0.15), Vector2(0.3, 0.3)))
	return out.filter(func(b): return b.size.x > 0.0 and b.size.y > 0.0)


func t_ac5_paths():
	if not await fresh("5-6") or not offers(["scenery", "horse_node"]):
		return done()
	var walls := _walls()
	for to in ["paddock", "arena", "stall", "meadow", "paddock", "meadow", "arena", "meadow", "stall", "arena", "paddock", "stall"]:
		core.travel_to(to)
		for i in 400:
			tick(0.1)
			var p := flat(world.player().global_position)
			if not expect(not _inside(p, walls), "the path to %s goes through something at %s" % [to, p]):
				return done()
			if core.location() == to and core.travel_state().is_empty():
				break
		expect_eq(core.location(), to, "the trip")
	for course in ["pony", "meadow"]:
		if not await start_ride(course):
			return done()
		var ok := await _ride_course(func():
			var p := flat(world.horse_node(core.selected_horse()).global_position)
			return expect(not _inside(p, walls), "%s goes through something at %s" % [course, p]), 0.1)
		expect(ok, "%s was not ridden to the end" % course)
		core.dismount()
	return done()


## Rides the started course to its end with good jumps; look() is called every step and stops the ride with false.
func _ride_course(look: Callable, dt: float) -> bool:
	var jumped := -1
	for i in roundi(150.0 / dt):
		var st: Dictionary = core.ride_state()
		if not st["on_course"]:
			return true
		steer(st)
		if jumped != st["obstacles_cleared"] and float(st["takeoff_in"]) <= 0.05:
			core.ride_input("jump")
			jumped = st["obstacles_cleared"]
		await step(dt)
		if not look.call():
			return false
	return false


# ---------------------------------------------------------------- AC-6 and AC-7

func t_ac6():
	if not await _ready_world() or not offers(["horse_node", "rider"]):
		return done()
	_ground_is_true()
	core.travel_to("paddock")
	_until_location("paddock")
	var b := human_body(world.player(), "the walking character")
	if b == null:
		return done()
	for place in PLACES:
		core.travel_to(place)
		_until_location(place)
		var spot := flat(world.player().global_position)
		for dir in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			_put(spot)
			for leg in 5:
				_walk(dir, 2.5)
				var low := INF
				for i in 8:      # a few frames of a step: one foot is always down
					world.walk(core, dir, 0.05)
					await step(0.05)
					for foot in ["Foot.L", "Foot.R"]:
						var gap := b.lowest(b.group([foot])) - ground_under(b.bone(foot))
						low = minf(low, absf(gap))
						expect(gap > -TOUCH - 0.003, "the character sinks %.2f m into the ground at %s" % [-gap, b.bone(foot)])
				expect(low <= TOUCH, "the character's feet are %.2f m from the ground near %s" % [low, world.player().global_position])
				if has_problems():
					return done()
	for age in ["7-9", "5-6"]:
		for type in ["horse", "pony"]:
			if not await fresh(age, type) or not await start_ride("pony" if age == "7-9" else "meadow"):
				return done()
			var h := horse_body()
			if h == null:
				return done()
			var gaits := ["halt", "walk", "trot", "canter"] if age == "7-9" else ["trot"]
			for g in gaits:
				if age == "7-9":
					set_gait(g)
					await steps(0.6)
				var low := {}
				for i in 45:
					await step()
					var l := legs(h)
					for f in FEET:
						low[f] = minf(low.get(f, INF), l[f].y)
				for f in FEET:
					expect(absf(low[f]) <= TOUCH + 0.003, "%s in %s: hoof %s comes to %.2f m from the ground, not within 5 cm" % [type, g, f, low[f]])
	return done()


## ground_height() must agree with the ground that is drawn.
func _ground_is_true() -> void:
	var checked := 0
	var spot := flat(world.player().global_position)
	for n in thing_nodes("ground"):
		for g in Body.drawn(n):
			if not (g is MeshInstance3D):
				continue
			for s in g.mesh.get_surface_count():
				var pts: PackedVector3Array = g.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
				for i in range(0, pts.size(), maxi(1, pts.size() / 2000)):
					var p: Vector3 = g.global_transform * pts[i]
					if flat(p).distance_to(spot) > 150.0:
						continue
					checked += 1
					var d: float = p.y - world.ground_height(flat(p))
					if not expect(d < 0.02, "the drawn ground at %s is %.2f m above ground_height()" % [p, d]):
						return
	expect(checked > 3, "no ground mesh to compare ground_height() with")


func _touches(t: Dictionary, c: Vector3) -> bool:
	var mesh: Mesh = t["node"].multimesh.mesh
	if not _faces.has(mesh):
		_faces[mesh] = mesh.get_faces()
	var at: Vector3 = t["transform"].affine_inverse() * c
	var near: float = 0.4 / t["transform"].basis.get_scale().x
	for p in _faces[mesh]:
		if p.distance_to(at) < near:
			return true
	return false


var _faces := {}


func t_ac7():
	if not await _ready_world() or not offers(["horse_node", "obstacles"]):
		return done()
	var solids := []
	for kind in ["building", "tree_birch", "tree_broadleaf", "tree_conifer", "fence", "bush", "rock"]:
		for t in things(kind):
			var b := thing_box(t)
			if kind == "building":
				b = AABB(b.position + Vector3(EAVES, 0, EAVES), b.size - Vector3(2.0 * EAVES, 0.5, 2.0 * EAVES))
			elif kind.begins_with("tree"):
				b = AABB(b.position + b.size * 0.15, b.size * 0.7)
			if b.size.x > 0.0 and b.size.z > 0.0:
				# There is air between branches: inside a tree or bush means closer than 40 cm to its wood or leaves.
				solids.append([kind, b, t if (kind.begins_with("tree") or kind == "bush") and t["node"] is MultiMeshInstance3D else null])
	var look := func() -> bool:
		var c: Vector3 = world.camera().global_position
		if not expect(c.y > ground_under(c) + 0.2, "the camera is under or in the ground at %s" % c):
			return false
		for s in solids:
			if s[1].has_point(c) and (s[2] == null or _touches(s[2], c)):
				return expect(false, "the camera is inside a %s at %s" % [s[0], c])
		return true
	for place in PLACES:
		core.travel_to(place)
		for i in 300:
			tick(0.1)
			if not look.call():
				return done()
			if core.travel_state().is_empty():
				break
		var spot := flat(world.player().global_position)
		for dir in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			world.debug_place_player(spot)
			for i in 60:
				world.walk(core, dir, 0.1)
				tick(0.1)
				if not look.call():
					return done()
	for course in ["pony", "meadow"]:
		if not await fresh("5-6") or not await start_ride(course):
			return done()
		if not await _ride_course(look, 0.1):
			return done()
	return done()
