extends Node3D
## The 3D farm (FR-030 to FR-034): puts the parts together and shows the state of the logic facade (src/core/core.gd)
## every frame. The only thing it tells the facade is which place the walking character entered (arrive_on_foot).
## The parts: farm_map (where things are), landscape, buildings, plants, obstacle, horse, tack, person, walker,
## ride_view, follow_camera, quality.

const Catalog = preload("res://src/core/catalog.gd")
const Map = preload("res://src/game/farm_map.gd")
const Landscape = preload("res://src/game/landscape.gd")
const Buildings = preload("res://src/game/buildings.gd")
const Plants = preload("res://src/game/plants.gd")
const Obstacle = preload("res://src/game/obstacle.gd")
const Horse = preload("res://src/game/horse.gd")
const Tack = preload("res://src/game/tack.gd")
const Person = preload("res://src/game/person.gd")
const RideView = preload("res://src/game/ride_view.gd")
const FollowCamera = preload("res://src/game/follow_camera.gd")
const Quality = preload("res://src/game/quality.gd")
const Walker = preload("res://src/game/walker.gd")
const ViewTurn = preload("res://src/game/view_turn.gd")

const SPOT := Map.SPOT
const BOUNDS := Map.BOUNDS
const NORTH := 90.0                          # so the character and the view look at the beginning and after a trip
const VIEW_SECONDS := 1.5                    # the lower view of the stable comes and goes in so long
const HORSE_BONES := ["Torso", "Torso3", "Back", "Neck1", "Neck3", "Head"]
const HORSE_SPACE := 0.6                     # metres around these bones where the camera may not be
const CONTENT_SECONDS := 3.4                 # after grooming the horse is still looked at for so long
const CARE_CAMERA := [Vector3(1.0, 1.9, 5.2), Vector3(-1.0, 0.95, 0.0)]      # from and to, relative to the horse
const LEAD_GAITS := [[2.4, "walk"], [4.4, "trot"], [INF, "canter"]]

var walk_pos: Vector2 = Map.SPOT["stall"]    # the walking character on the ground plane
var _walker := Walker.new()
var _landscape: Landscape
var _buildings: Buildings
var _plants: Plants
var _obstacles := {}                         # course id -> Array of Obstacle
var _player: Person
var _rider: Person
var _camera: FollowCamera
var _horses := {}                            # horse id -> Horse
var _tacks := {}                             # horse id -> Tack
var _selected := ""
var _ride := RideView.new()
var _shadow_size := 0
var _face := NORTH
var _turn := ViewTurn.new()
var _walks := false                          # walk() was called for this frame
var _cut := false                            # the character was put elsewhere in this frame
var _on_foot := false                        # the last picture was the walking view
var _low := 1.0                              # how much of the lower view of the stable is shown
var _at := ""                                # the place the character was last put in or walked into
var _trip := {}                              # the trip that is shown: {to, horse, player, animal}
var _arrived := false                        # after a trip: the view turns to the north until the next step
var _shown_pos := Vector2.INF                # where the character was drawn last
var _care_left := 0.0
var _names := {}
var _wind := 0.0


func _ready() -> void:
	_landscape = Landscape.new()
	add_child(_landscape)
	_buildings = Buildings.new()
	add_child(_buildings)
	_plants = Plants.new()
	_plants.setup(_landscape.height)
	add_child(_plants)
	for id in Map.TRACK_START:
		_build_course(id)
	_walker.add(_buildings.solids)
	_walker.add(_plants.solids)
	_player = Person.new()
	_player.name = "Player"
	add_child(_player)
	_player.visible = false
	_rider = Person.new()
	_rider.name = "Rider"
	add_child(_rider)
	_rider.helmet()
	_rider.visible = false
	_camera = FollowCamera.new()
	_camera.blocked = camera_blocked
	_camera.ground = ground_height
	add_child(_camera)
	_camera.make_current()
	set_quality("medium")


func _exit_tree() -> void:
	# The shared meshes and materials go with the world, so nothing is left when the game closes.
	for part in [Horse, Horse.Hair, Tack, Obstacle, Plants.Materials]:
		part.clear()


func _build_course(id: String) -> void:
	var list := []
	var c: Dictionary = Catalog.COURSES[id]
	for i in c["obstacles"].size():
		var at := Map.track_point(id, float(c["obstacles"][i]))
		var o := Obstacle.new()
		o.name = "Obstacle_%s_%d" % [id, i + 1]
		o.position = Vector3(at[0].x, 0, at[0].y)
		o.rotation_degrees.y = at[1]
		add_child(o)
		o.setup(float(c["heights_cm"][i]) / 100.0)
		list.append(o)
		var across := Map.direction(float(at[1]) + 90.0).abs() * 2.5 + Vector2(0.2, 0.2)
		_walker.add([Rect2(at[0] - across, across * 2.0)])
	_obstacles[id] = list


# ---------------------------------------------------------------- what the game and the tests ask for

func player() -> Node3D:
	return _player


func rider() -> Node3D:
	return _rider


func horse_node(horse_id: String) -> Node3D:
	return _horses.get(horse_id)


func helmet() -> Node3D:
	return _rider.helmet()


func _tack() -> Tack:
	return _tacks.get(_selected)


func saddle() -> MeshInstance3D:
	return _tack().saddle if _tack() != null else null


func saddle_cloth() -> MeshInstance3D:
	return _tack().cloth if _tack() != null else null


func reins() -> Array:
	return _tack().reins if _tack() != null else []


func obstacles(course_id: String) -> Array:
	return _obstacles[course_id].map(func(o): return {"posts": o.posts, "rails": o.rails})


func camera() -> Camera3D:
	return _camera


func ground_height(p: Vector2) -> float:
	return _landscape.height(p)


func shadow_size() -> int:
	return _shadow_size


func scenery(kind: String) -> Array:
	if kind == "ground":
		return [{"node": _landscape.ground, "transform": _landscape.ground.global_transform}]
	if kind == "grass":
		return _plants.grass()
	return _buildings.scenery.get(kind, _plants.scenery.get(kind, [])).duplicate()


func solids() -> Array[Rect2]:
	return _walker.solids.duplicate()


func blocked(p: Vector2) -> bool:
	return _walker.blocked(p)


func place_at(p: Vector2) -> String:
	return Map.place_at(p)


## FR-032 AC-5: the points of a walk from p to a place. From open ground it goes straight to the yard and not through the
## gate of the place that was entered last; what stands in the way of the first stretch is walked around.
func route(p: Vector2, to: String) -> Array:
	var pts := Map.route(p, Map.place_at(p), to, Map.SPOT[to])
	return [p] + _walker.way(p, pts[1]) + pts.slice(2)


## Test hook: puts the walking character at p unless something solid is there. The UI cannot reach it, and like the
## facade's debug_set_bar it does nothing in the release exe.
func debug_place_player(p: Vector2) -> void:
	if OS.is_debug_build() and _walker.can_stand(p):
		walk_pos = p


func set_quality(level: String) -> void:
	set_picture(Catalog.LEVEL_PARTS[level])


## FR-039: the four parts of the 3D picture.
func set_picture(parts: Dictionary) -> void:
	_shadow_size = Quality.apply(parts, get_viewport(), _landscape.sun, _plants)


## FR-020 AC-1: the hooves that are seen moving, under a rider or led by hand: {gait, surface}, or {} when the chosen horse
## stands.
func hooves() -> Dictionary:
	var h: Horse = _horses.get(_selected)
	if h == null or not h.walks():
		return {}
	return {"gait": h.gait, "surface": Map.surface_at(Vector2(h.position.x, h.position.z))}


## FR-020 AC-8: metres from the character, or from the ridden horse, to the nearest horse that stands in its box; INF when there is none
## or no player is open.
func boxed_horse_distance() -> float:
	var ear: Node3D = _horses[_selected] if _rider.visible else _player
	var near := INF
	for h: Horse in _horses.values():
		var p := Vector2(h.position.x, h.position.z)
		if ear.visible and h.visible and Map.STALLS.any(func(s): return p.distance_to(s) < 0.3):
			near = minf(near, p.distance_to(Vector2(ear.position.x, ear.position.z)))
	return near


# ---------------------------------------------------------------- walking

## FR-004 AC-5: the direction in the world of a direction on the screen (x = right, y = down), as the last picture showed it.
func from_screen(dir: Vector2) -> Vector2:
	var ahead := -_camera.global_basis.z
	return dir.rotated(Vector2.UP.angle_to(Vector2(ahead.x, ahead.z)))


## FR-004 AC-1/AC-3: walks the character in direction dir of the world (x = east, y = south, length up to 1) on the
## farm, and tells the facade when it walks into a place. Does nothing while riding or during a trip.
func walk(core, dir: Vector2, delta: float) -> void:
	if core.screen() != "farm" or core.rider_state()["mounted"] or not core.travel_state().is_empty():
		return
	if dir.length() > 1.0:
		dir = dir.normalized()
	if dir.length() < 0.05 or core.care_action() != "":
		return
	_care_left = 0.0      # the look at the groomed horse ends with the first step, so the character is seen to walk
	walk_pos = _walker.walk(walk_pos, dir, delta, _horses.values())
	_face = Map.yaw_of(dir)
	_walks = true
	_arrived = false
	var place := Map.place_at(walk_pos)
	if place != "" and place != core.location() and core.arrive_on_foot(place):
		_at = place


# ---------------------------------------------------------------- showing the state

## Called every frame with the facade, delta seconds after the last time. In a stopped game delta is 0 and only the view still moves:
## view_delta, the real time, lets a turn come to rest.
func show_state(core, delta: float, view_delta := delta) -> void:
	_wind += delta
	RenderingServer.global_shader_parameter_set("wind_time", _wind)
	var list: Array = core.horses()
	_selected = core.selected_horse()
	_keep_horses(core, list)
	_follow_trip(core)
	_show_player(core, delta)
	for h in list:
		_show_horse(core, h, delta)
	_show_rider(core, delta)
	_show_obstacles(core, delta)
	_show_camera(core, delta, view_delta, list.is_empty())
	_walks = false
	_cut = false


## What just happened in the logic: jumps, and what the horse does after care, food or an empty bar.
func on_event(e: Dictionary) -> void:
	match e.get("type", ""):
		"jump":
			_ride.press(e["clean"], e["obstacle"])
		"horse_reaction":
			var h: Horse = _horses.get(e["horse_id"])
			if h == null:
				return
			match e.get("cause", ""):
				"food", "water":
					h.eat()
				"treat":
					h.be_happy()
				_:
					h.be_content()
					_care_left = CONTENT_SECONDS
		"horse_signal":
			var h: Horse = _horses.get(e["horse_id"])
			if h != null:
				h.look_at_place(_wanted_place(h, e["need"]))


func _wanted_place(h: Horse, need: String) -> Vector3:
	match need:
		"water":
			return Vector3(Map.WELL.x, 0, Map.WELL.y)
		"clean":
			return _player.position
	var side := Map.direction(h.yaw + 70.0) * 2.0      # its hay and its bed are close by
	return h.position + Vector3(side.x, 0, side.y)


func _keep_horses(core, list: Array) -> void:
	for h in list:
		var id: String = h["id"]
		if _horses.has(id) and _horses[id].type != h["type"]:
			_horses[id].free()
			_horses.erase(id)
		if not _horses.has(id):
			var node := Horse.new()
			node.name = "Horse_" + id
			node.setup(h["type"])
			add_child(node)
			_horses[id] = node
			var tack := Tack.new()
			tack.setup(node)
			_tacks[id] = tack
		_horses[id].set_coat(h["coat"])
		_show_name(core, h)
	for id in _horses:
		_horses[id].visible = list.any(func(h): return h["id"] == id)


## FR-005 AC-2: the horse's name on the sign over its stall.
func _show_name(core, h: Dictionary) -> void:
	var letters: String = core.profile().get("letter_case", "lower")
	var key := "%s|%s" % [h["name"], letters]
	if _names.get(h["stall"], "") == key:
		return
	_names[h["stall"]] = key
	var sign_: Label3D = _buildings.signs[int(h["stall"]) - 1]
	sign_.font = load(core.font_path(letters))
	sign_.text = core.format_case(h["name"], letters)
	var long := sign_.font.get_string_size(sign_.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sign_.font_size).x
	sign_.pixel_size = minf(Buildings.SIGN_PIXEL, Buildings.SIGN_WIDTH / maxf(long, 1.0))      # a long name fits its board


## Starts, follows and ends the trip that is shown (FR-004 AC-2).
func _follow_trip(core) -> void:
	var t: Dictionary = core.travel_state()
	if t.is_empty():
		if not _trip.is_empty() and core.location() == _trip["to"]:      # it stands there as always, and the view turns there gently
			_at = _trip["to"]
			walk_pos = Map.SPOT[_at]
			_face = NORTH
			_arrived = true
		_trip = {}
		return
	if _trip.is_empty() or _trip["to"] != t["to"] or _trip["horse"] != t["horse"]:
		var to: String = t["to"]
		_trip = {"to": to, "horse": t["horse"], "player": route(walk_pos, to)}
		var from: String = core.horse_location()
		_trip["animal"] = Map.led_route(from, to, _horse_spot(core, from), _horse_spot(core, to))
	_trip["progress"] = t["progress"]


func _horse_spot(core, place: String) -> Vector2:
	if place != "stall":
		return Map.HORSE_SPOT[place]
	for h in core.horses():
		if h["id"] == core.selected_horse():
			return Map.STALLS[int(h["stall"]) - 1]
	return Map.STALLS[0]


func _grooming(core) -> bool:
	return core.screen() == "farm" and core.location() == "stall" and _trip.is_empty() \
		and (core.care_action() != "" or _care_left > 0.0)


## Puts the character where the facade says it is: along the way during a trip, on the place's spot after a trip, a
## load or a gate; otherwise where it walked.
func _show_player(core, delta: float) -> void:
	_care_left = maxf(0.0, _care_left - delta)
	var loc: String = core.location()
	_player.visible = loc != "" and not core.rider_state()["mounted"]
	if loc == "":
		_at = ""      # no profile: the next one starts on its own saved place
	elif not _trip.is_empty():
		_care_left = 0.0
		var pts: Array = _trip["player"]
		var at := Map.along(pts, Map.trip_distance(Map.length(pts), _trip["progress"]))
		_cut = walk_pos.distance_to(at[0]) > 2.0      # after the part that is left out
		walk_pos = at[0]
		_face = at[1]
	elif loc != _at:      # a player was opened, or the gate let the character through
		_at = loc
		walk_pos = Map.SPOT[loc]
		_face = NORTH
		_cut = true
	if not _player.visible:
		_shown_pos = walk_pos
		return
	_player.brushing = _grooming(core) and core.care_action() != ""
	if _player.brushing:      # it really stands there now, so it walks on from there afterwards
		walk_pos = Map.GROOM_PLAYER
		_face = NORTH
	var p := walk_pos
	var moved := p.distance_to(_shown_pos) if _shown_pos != Vector2.INF else 0.0
	_shown_pos = p
	_player.position = Vector3(p.x, _landscape.height(p), p.y)
	_player.turn_to(_face)
	_player.set_face(core.profile()["avatar"]["face"])
	if delta > 0.0:
		_player.speed = moved / delta if moved < 2.0 else 0.0
		_player.update(delta)


func _show_horse(core, h: Dictionary, delta: float) -> void:
	var node: Horse = _horses[h["id"]]
	var chosen: bool = h["id"] == _selected
	var home: Vector2 = Map.STALLS[int(h["stall"]) - 1]
	var p := home
	var yaw: float = Map.HORSE_YAW["stall"]
	node.jump_phase = -1.0
	node.lift = 0.0
	node.lying = core.horse_status(h["id"])["colic"]
	var speed := 0.0
	if chosen and core.rider_state()["mounted"]:
		_show_ride(core, node, delta)
		p = _ride.place
		yaw = _ride.yaw
		speed = _ride.speed
		node.gait = _ride.gait
	elif chosen and not _trip.is_empty() and _trip["horse"]:
		var pts: Array = _trip["animal"]
		var total := Map.length(pts)
		var d := Map.trip_distance(total, _trip["progress"])
		var at := Map.along(pts, d)
		p = at[0]
		# It turns into its resting position over the last steps (into the stall it backs).
		yaw = rad_to_deg(lerp_angle(deg_to_rad(at[1]), deg_to_rad(Map.HORSE_YAW[_trip["to"]]), smoothstep(total - 2.2, total, d)))
		var moved := p.distance_to(Vector2(node.position.x, node.position.z))
		if delta > 0.0:
			speed = moved / delta if moved < 2.0 else node.speed
		else:
			speed = node.speed
		for g in LEAD_GAITS:
			if speed < g[0]:
				node.gait = g[1]
				break
	elif chosen:
		var place: String = core.horse_location()
		p = _horse_spot(core, place)
		yaw = Map.HORSE_YAW[place]
		if _grooming(core):
			p = Map.GROOM_HORSE
			yaw = 0.0
	node.position = Vector3(p.x, 0, p.y)
	node.yaw = yaw
	node.speed = speed
	node.update(delta)


func _show_ride(core, node: Horse, delta: float) -> void:
	var rs: Dictionary = core.ride_state()
	var finished: bool = not core.last_ride_result().is_empty()
	var course := Map.course_at(core.location())
	_ride.step(course, rs, node.size / 0.44, Catalog.is_small(core.profile()["age_group"]), finished,
		delta if core.screen() == "ride" else 0.0)
	node.jump_phase = _ride.jump_phase
	node.lift = _ride.lift
	if _ride.knocked >= 0:
		_obstacles[course][_ride.knocked].knock()


func _show_rider(core, delta: float) -> void:
	var mounted: bool = core.rider_state()["mounted"]
	for id in _tacks:
		_tacks[id].visible = mounted and id == _selected
	if not mounted:
		_rider.visible = false
		_ride.leave()
		return
	var horse: Horse = _horses[_selected]
	_rider.set_face(core.profile()["avatar"]["face"])
	if not _rider.visible:
		_rider.visible = true
		_rider.sit(horse.size)
	_tacks[_selected].update(_rider, _ride.turning, _ride.fold, delta)
	_rider.place_helmet()


func _show_obstacles(core, delta: float) -> void:
	var rs: Dictionary = core.ride_state()
	var riding: String = Map.course_at(core.location()) if rs["on_course"] and core.rider_state()["mounted"] else ""
	for id in _obstacles:
		for i in _obstacles[id].size():
			var o: Obstacle = _obstacles[id][i]
			o.glow(id == riding and rs["obstacle_glow"] and i == int(rs["obstacles_cleared"]))
			if o.down() and (not core.rider_state()["mounted"] or id == riding and int(rs["obstacles_cleared"]) == 0 and float(rs["progress"]) < 0.02):
				o.put_up()      # a new ride starts with every rail in place
			o.update(delta)


func _show_camera(core, delta: float, view_delta: float, empty: bool) -> void:
	var was_on_foot := _on_foot
	_on_foot = not empty and not core.rider_state()["mounted"] and not _grooming(core)
	if not _on_foot:      # the walking view begins behind the standing character, also when a step ends the look at the groomed horse
		_turn.cut(_face)
	if empty:
		_camera.stand(Vector3(3.6, 2.4, 9.8), Vector3(-1.2, 2.2, -8.0))
	elif core.rider_state()["mounted"]:
		var h: Horse = _horses[_selected]
		_camera.ride(h.position + Vector3(0, _ride.lift * 0.4, 0), h.yaw, delta, _ride.cut)
	elif _grooming(core):
		var h := _horses[_selected].position as Vector3
		_camera.stand(h + CARE_CAMERA[0], h + CARE_CAMERA[1])
	else:
		_show_walking_view(core, delta, view_delta, not was_on_foot)


## begins: the last picture was not the walking view. FR-004 AC-8: then, and when the character was put elsewhere, the camera is there at
## once, without a flight. Only the character that was put elsewhere also has the view turned at once.
func _show_walking_view(core, delta: float, view_delta: float, begins: bool) -> void:
	var cut := _cut or begins
	var low := 1.0 if core.location() == "stall" else 0.0
	_low = low if cut else move_toward(_low, low, delta / VIEW_SECONDS)
	if _cut:
		_turn.cut(_face)
	elif core.screen() == "farm" and (_walks or _arrived or not _trip.is_empty()):
		_turn.turn(_face, view_delta)
	else:
		_turn.rest(view_delta)
	_camera.walk(_player.position, _turn.yaw, _turn.left, FollowCamera.between(FollowCamera.FOOT, FollowCamera.STALL, smoothstep(0.0, 1.0, _low)), delta, cut)


## Whether the camera may not be at p: in a building, a tree, a bush, a rock or a horse. Fences are lower than the camera ever is.
func camera_blocked(p: Vector3) -> bool:
	if _buildings.in_building(p):
		return true
	if not _rider.visible:
		for h: Horse in _horses.values():
			if h.visible and h.position.distance_to(p) < 4.0 and HORSE_BONES.any(func(n): return h.bone(n).origin.distance_to(p) < HORSE_SPACE):
				return true
	return _plants.in_leaves(p)
