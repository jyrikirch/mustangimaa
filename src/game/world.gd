extends Node3D
## The 3D farm built from simple shapes: stable, paddock, arena, meadow, the two horses and the rider.
## It only shows the state of the logic facade (src/core/core.gd); it changes nothing in it.

const Catalog = preload("res://src/core/catalog.gd")

## Where each place is on the farm (metres).
const PLACE_POS := {"stall": Vector3(-18, 0, 0), "paddock": Vector3(0, 0, 0), "arena": Vector3(30, 0, 0),
	"meadow": Vector3(0, 0, -70)}
## Start point and start direction (degrees, 0 = +x) of each course track.
const TRACK_START := {"pony": [Vector3(10, 0, 4), 0.0], "meadow": [Vector3(-40, 0, -50), 0.0]}
const SURFACE := {"stall": "wood", "paddock": "grass", "arena": "sand", "meadow": "grass"}

var _horses := {}          # horse id -> Node3D
var _rider: Node3D
var _helmet: MeshInstance3D
var _camera: Camera3D
var _obstacles := {}       # course id -> Array of Node3D
var _bounce := 0.0
var _bounce_id := ""
var _cam_target := Vector3.ZERO
var _cam_yaw := 0.0


func _ready() -> void:
	_build_land()
	_build_stable()
	_build_fence(PLACE_POS["paddock"], Vector2(16, 12))
	_build_fence(PLACE_POS["arena"] + Vector3(10, 0, 4), Vector2(66, 22))
	for id in TRACK_START:
		_build_course(id)
	_build_trees()
	_rider = _build_rider()
	_camera = Camera3D.new()
	_camera.fov = 60.0
	add_child(_camera)
	_camera.make_current()


## Called every frame with the facade.
func show_state(core, delta: float) -> void:
	var list: Array = core.horses()
	for h in list:
		if not _horses.has(h["id"]):
			_horses[h["id"]] = _build_horse(h["type"])
		_paint(_horses[h["id"]], h["coat"])
	for id in _horses:
		_horses[id].visible = list.any(func(h): return h["id"] == id)
	if list.is_empty():
		_place_camera(PLACE_POS["paddock"], 0.0, delta)
		return
	var sel: String = core.selected_horse()
	var other_slot := 0
	var focus := Vector3.ZERO
	var yaw := 0.0
	for h in list:
		var node: Node3D = _horses[h["id"]]
		if h["id"] != sel:
			node.position = PLACE_POS["stall"] + Vector3(-3 + 6 * other_slot, 0, 2)
			node.rotation_degrees.y = 90.0
			other_slot += 1
			continue
		var pose := _selected_pose(core, h)
		node.position = pose[0]
		node.rotation_degrees.y = pose[1]
		focus = pose[0]
		yaw = pose[1]
		_animate(node, h["id"], core, delta)
		_rider.visible = core.rider_state()["mounted"]
		if _rider.visible:
			_rider.position = node.position + Vector3(0, 1.45 if h["type"] == "horse" else 1.15, 0)
			_rider.rotation_degrees.y = yaw
	_place_camera(focus, yaw, delta)
	var rs: Dictionary = core.ride_state()
	for id in _obstacles:
		for i in _obstacles[id].size():
			var glow: bool = rs["on_course"] and rs["obstacle_glow"] and i == rs["obstacles_cleared"]
			_obstacles[id][i].get_child(0).material_override.emission_enabled = glow


func react(horse_id: String) -> void:
	_bounce = 0.6
	_bounce_id = horse_id


func surface(core) -> String:
	return SURFACE.get(core.location(), "grass")


func _selected_pose(core, h: Dictionary) -> Array:
	var rs: Dictionary = core.ride_state()
	if core.screen() == "ride" and rs["on_course"]:
		var id := _course_at(core.location())
		var p: Array = _track_point(id, float(rs["progress"]) * float(Catalog.COURSES[id]["finish"]))
		return [p[0], float(TRACK_START[id][1]) + float(rs["heading"])]
	var loc: String = core.location()
	if core.screen() == "ride":
		var start: Array = TRACK_START[_course_at(loc)]
		return [start[0], start[1]]
	var p: Vector3 = PLACE_POS.get(loc, PLACE_POS["paddock"])
	return [p + Vector3(0, 0, 3), 90.0]


func _course_at(place: String) -> String:
	for id in Catalog.COURSES:
		if Catalog.COURSES[id]["location"] == place:
			return id
	return "pony"


## Position and direction along a course track at distance d (segments are [from_distance, heading]).
func _track_point(course_id: String, d: float) -> Array:
	var start: Array = TRACK_START[course_id]
	var p: Vector3 = start[0]
	var segs: Array = Catalog.COURSES[course_id]["segments"]
	var dir_deg: float = start[1]
	for i in segs.size():
		var from: float = segs[i][0]
		var to: float = segs[i + 1][0] if i + 1 < segs.size() else INF
		if d <= from:
			break
		dir_deg = start[1] + float(segs[i][1])
		var run := minf(d, to) - from
		p += Vector3(cos(deg_to_rad(dir_deg)), 0, -sin(deg_to_rad(dir_deg))) * run
	return [p, dir_deg]


func _animate(node: Node3D, id: String, core, delta: float) -> void:
	var gait: String = core.ride_state()["gait"] if core.rider_state()["mounted"] else "halt"
	var speed: float = {"halt": 0.0, "walk": 4.0, "trot": 8.0, "canter": 11.0}[gait]
	var t := Time.get_ticks_msec() / 1000.0
	node.get_node("Body").position.y = 0.05 * absf(sin(t * speed)) if speed > 0.0 else 0.0
	if _bounce > 0.0 and _bounce_id == id:
		_bounce -= delta
		node.get_node("Body").position.y = 0.25 * sin(_bounce * 10.0) ** 2
	var resting: bool = core.horse_status()["resting"]
	node.get_node("Body").rotation_degrees.z = -8.0 if resting else 0.0


func _place_camera(focus: Vector3, yaw: float, delta: float) -> void:
	_cam_target = _cam_target.lerp(focus, clampf(delta * 3.0, 0.0, 1.0))
	_cam_yaw = lerp_angle(deg_to_rad(_cam_yaw), deg_to_rad(yaw), clampf(delta * 2.0, 0.0, 1.0))
	_cam_yaw = rad_to_deg(_cam_yaw)
	var back := Vector3(-cos(deg_to_rad(_cam_yaw)), 0, sin(deg_to_rad(_cam_yaw)))
	_camera.position = _cam_target + back * 7.0 + Vector3(0, 3.5, 0)
	_camera.look_at(_cam_target + Vector3(0, 1.2, 0))


# ------------------------------------------------------------------ building

func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = _mat(color)
	parent.add_child(mi)
	return mi


func _build_land() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	sun.light_energy = 0.75
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.80, 0.95)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.45, 0.45, 0.5)
	add_child(env)
	_box(self, Vector3(260, 0.2, 260), Vector3(0, -0.1, -30), Color(0.38, 0.62, 0.27))
	_box(self, Vector3(66, 0.05, 22), PLACE_POS["arena"] + Vector3(10, 0.03, 4), Color(0.86, 0.76, 0.55))


func _build_stable() -> void:
	var p: Vector3 = PLACE_POS["stall"]
	_box(self, Vector3(14, 4, 10), p + Vector3(0, 2, -4), Color(0.55, 0.25, 0.18))
	_box(self, Vector3(15, 0.4, 11), p + Vector3(0, 4.2, -4), Color(0.3, 0.3, 0.32))
	_box(self, Vector3(12, 0.05, 6), p + Vector3(0, 0.03, 2), Color(0.6, 0.45, 0.28))
	_box(self, Vector3(0.6, 0.5, 0.6), p + Vector3(4, 0.25, 3), Color(0.25, 0.4, 0.75))


func _build_fence(center: Vector3, size: Vector2) -> void:
	var wood := Color(0.92, 0.9, 0.85)
	for side in [-1, 1]:
		_box(self, Vector3(size.x, 0.12, 0.12), center + Vector3(0, 1.0, side * size.y / 2), wood)
		_box(self, Vector3(0.12, 0.12, size.y), center + Vector3(side * size.x / 2, 1.0, 0), wood)


func _build_course(id: String) -> void:
	var list := []
	var c: Dictionary = Catalog.COURSES[id]
	for i in c["obstacles"].size():
		var pose := _track_point(id, float(c["obstacles"][i]))
		var node := Node3D.new()
		node.position = pose[0]
		node.rotation_degrees.y = pose[1] + 90.0
		add_child(node)
		var h := float(c["heights_cm"][i]) / 100.0
		var bar := _box(node, Vector3(3.0, 0.12, 0.12), Vector3(0, h, 0), Color(0.95, 0.3, 0.25))
		bar.material_override.emission = Color(1.0, 0.9, 0.3)
		bar.material_override.emission_energy_multiplier = 1.5
		for side in [-1.6, 1.6]:
			_box(node, Vector3(0.15, h + 0.4, 0.15), Vector3(side, (h + 0.4) / 2, 0), Color.WHITE)
		list.append(node)
	var end := _track_point(id, float(c["finish"]))
	_box(self, Vector3(0.2, 2.0, 0.2), end[0] + Vector3(0, 1, 2), Color(0.2, 0.5, 0.95))
	_box(self, Vector3(0.2, 2.0, 0.2), end[0] + Vector3(0, 1, -2), Color(0.2, 0.5, 0.95))
	_obstacles[id] = list


func _build_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 40:
		var p := Vector3(rng.randf_range(-110, 110), 0, rng.randf_range(-150, 80))
		if p.distance_to(PLACE_POS["meadow"]) < 45 or p.distance_to(Vector3(25, 0, 0)) < 45:
			continue
		_box(self, Vector3(0.5, 3, 0.5), p + Vector3(0, 1.5, 0), Color(0.4, 0.27, 0.15))
		_box(self, Vector3(2.6, 2.6, 2.6), p + Vector3(0, 4, 0), Color(0.18, 0.45, 0.2))


func _build_horse(type: String) -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	var k := 0.75 if type == "pony" else 1.0
	root.scale = Vector3(k, k, k)
	var coat := Color.SADDLE_BROWN
	var parts := [
		[Vector3(1.8, 0.75, 0.65), Vector3(0, 1.35, 0)],      # barrel
		[Vector3(0.45, 0.9, 0.4), Vector3(0.95, 1.85, 0)],    # neck
		[Vector3(0.7, 0.32, 0.32), Vector3(1.3, 2.25, 0)],    # head
	]
	for p in parts:
		_box(body, p[0], p[1], coat).name = "Coat%d" % body.get_child_count()
	for x in [-0.7, 0.7]:
		for z in [-0.22, 0.22]:
			_box(body, Vector3(0.18, 1.0, 0.18), Vector3(x, 0.5, z), coat).name = "Coat%d" % body.get_child_count()
	_box(body, Vector3(0.12, 0.7, 0.1), Vector3(-0.95, 1.2, 0), Color(0.15, 0.1, 0.08))   # tail
	_box(body, Vector3(0.5, 0.25, 0.08), Vector3(0.85, 2.15, 0), Color(0.15, 0.1, 0.08))  # mane
	add_child(root)
	return root


func _paint(node: Node3D, coat_id: String) -> void:
	var color: Color = Catalog.COAT_RGB.get(coat_id, Color.SADDLE_BROWN)
	for part in node.get_node("Body").get_children():
		if String(part.name).begins_with("Coat"):
			part.material_override.albedo_color = color


func _build_rider() -> Node3D:
	var r := Node3D.new()
	_box(r, Vector3(0.35, 0.6, 0.35), Vector3(0, 0.3, 0), Color(0.2, 0.45, 0.8))
	_box(r, Vector3(0.28, 0.28, 0.28), Vector3(0, 0.78, 0), Color(0.95, 0.8, 0.68))
	_helmet = _box(r, Vector3(0.34, 0.16, 0.34), Vector3(0, 0.98, 0), Color(0.1, 0.1, 0.12))
	r.visible = false
	add_child(r)
	return r
