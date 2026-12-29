extends RefCounted
## Where everything is on the farm (metres; x = east, y of a Vector2 = z = south). Pure data and geometry without
## nodes: places, fences, buildings, the "Kuhu lähme?" routes and the two course tracks.

const Catalog = preload("res://src/core/catalog.gd")

const ZONES := {"stall": Rect2(-25, 1, 14, 8), "paddock": Rect2(-8, -6, 16, 12), "arena": Rect2(9, -7, 70, 22),
	"meadow": Rect2(-60, -110, 100, 75)}
const PADDOCK_FENCE := Rect2(-8, -6, 16, 12)
const ARENA_FENCE := Rect2(9, -7, 70, 22)
## Gate openings on the south side of the two fences: from x to x.
const PADDOCK_GATE := Vector2(-1.8, 1.8)
const ARENA_GATE := Vector2(28, 32)
## The fence around the whole farm; what lies inside is flat.
const FARM_FENCE := Rect2(-68, -122, 150, 156)
const BOUNDS := Rect2(-67.6, -121.6, 149.2, 155.2)

## The two stalls are the bays of the open barn; the horses look out to the south.
const STABLE := Vector2(-18, -1.7)
const STABLE_SIZE := 1.15        # so high that the big horse's head is seen under the eaves
const STABLE_FLOOR := 0.247      # the barn model's floor is this high; it is sunk so hooves stand on it
const STALLS := [Vector2(-19.41, -0.35), Vector2(-16.59, -0.35)]
const WOODEN := Rect2(-21.0, -5.0, 6.0, 6.4)      # the floor of the two stalls
const WELL := Vector2(-12.7, 1.9)
## Other buildings: model -> [place, turn in degrees, scale, metres the roof hangs over the walls]. The barn has hardly any eaves at the
## back, and the silo is round and has none.
const BUILDINGS := {"BigBarn": [Vector2(1.0, -18.0), 0.0, 1.25, 0.15], "Silo": [Vector2(-6.4, -23.0), 0.0, 1.0, 0.0],
	"Windmill": [Vector2(13.5, -19.0), 20.0, 1.0, 0.0]}
## Where a horse is brought out to be groomed, and where the player stands beside it.
const GROOM_HORSE := Vector2(-17.6, 5.2)
const GROOM_PLAYER := Vector2(-17.75, 6.05)

## Where the player and the selected horse stop at each place, and how the horse stands there (degrees, 0 = east).
const SPOT := {"stall": Vector2(-18, 4.4), "paddock": Vector2(-1.8, 1.2), "arena": Vector2(28, 9.6),
	"meadow": Vector2(-2, -64)}
const HORSE_SPOT := {"paddock": Vector2(0.6, 0.2), "arena": Vector2(30.4, 8.6), "meadow": Vector2(0.4, -65)}
const HORSE_YAW := {"stall": -90.0, "paddock": 200.0, "arena": 200.0, "meadow": 200.0}

## "Kuhu lähme?" routes: from each place's spot out to the yard hub, through the gates and around the buildings.
const HUB := Vector2(-9.5, 12)
const ROUTE := {"stall": [Vector2(-18, 12)], "paddock": [Vector2(0, 6), Vector2(0, 12)],
	"arena": [Vector2(30, 15), Vector2(30, 19), Vector2(-9.5, 19)], "meadow": [Vector2(-9.5, -30)]}
## A trip longer than twice this is shown as leaving and arriving, without the long way between.
const TRIP_SHOWN := 6.5
const LEAD_ASIDE := 1.1

## Start point and start direction (degrees, 0 = east, growing to the left) of each course track.
const TRACK_START := {"pony": [Vector2(15.5, 4), 0.0], "meadow": [Vector2(-40, -102), 0.0]}
const CORNER := 5.0        # a turn of the track is ridden as a curve that starts this far before the corner


static func place_at(p: Vector2) -> String:
	for place in ZONES:
		if ZONES[place].has_point(p):
			return place
	return ""


## FR-020 AC-1: what a hoof at p steps on.
static func surface_at(p: Vector2) -> String:
	if WOODEN.has_point(p):
		return "wood"
	return "sand" if ZONES["arena"].has_point(p) else "grass"


static func course_at(place: String) -> String:
	for id in Catalog.COURSES:
		if Catalog.COURSES[id]["location"] == place:
			return id
	return "pony"


static func direction(yaw: float) -> Vector2:
	return Vector2(cos(deg_to_rad(yaw)), -sin(deg_to_rad(yaw)))


static func yaw_of(d: Vector2) -> float:
	return rad_to_deg(atan2(-d.y, d.x))


## FR-004 AC-2: the points of a walk from p (in place from) to the spot of place to.
static func route(p: Vector2, from: String, to: String, end: Vector2) -> Array:
	var pts: Array = [p]
	pts.append_array(ROUTE.get(from, []))
	pts.append(HUB)
	var back: Array = ROUTE[to].duplicate()
	back.reverse()
	pts.append_array(back)
	pts.append(end)
	return pts


## The way of a horse led by hand: the same way, LEAD_ASIDE to the right of the one who leads it.
static func led_route(from_place: String, to: String, from: Vector2, end: Vector2) -> Array:
	var pts := route(from, from_place, to, end)
	var out := pts.duplicate()
	for i in range(1, pts.size() - 1):
		var d: Vector2 = ((pts[i] - pts[i - 1]).normalized() + (pts[i + 1] - pts[i]).normalized()).normalized()
		out[i] = pts[i] + Vector2(-d.y, d.x) * LEAD_ASIDE
	return out


static func length(pts: Array) -> float:
	var total := 0.0
	for i in pts.size() - 1:
		total += pts[i].distance_to(pts[i + 1])
	return total


## [point, direction in degrees] at distance d along the points.
static func along(pts: Array, d: float) -> Array:
	var yaw := 0.0
	for i in pts.size() - 1:
		var seg: float = pts[i].distance_to(pts[i + 1])
		if seg <= 0.0001:
			continue
		yaw = yaw_of(pts[i + 1] - pts[i])
		if d <= seg:
			return [pts[i].lerp(pts[i + 1], maxf(d, 0.0) / seg), yaw]
		d -= seg
	return [pts[pts.size() - 1], yaw]


## Distance walked at fraction f of a trip. The middle of a long trip is left out.
static func trip_distance(total: float, f: float) -> float:
	if total <= 2.0 * TRIP_SHOWN:
		return total * f
	var d := 2.0 * TRIP_SHOWN * f
	return d if f < 0.5 else total - 2.0 * TRIP_SHOWN + d


## The corner points of a course track: [[distance, point, direction], ...].
static func _corners(course_id: String) -> Array:
	var p: Vector2 = TRACK_START[course_id][0]
	var out := []
	var segs: Array = Catalog.COURSES[course_id]["segments"]
	for i in segs.size():
		# The logic's heading grows to the right, the direction on the map to the left.
		var yaw: float = float(TRACK_START[course_id][1]) - float(segs[i][1])
		out.append([float(segs[i][0]), p, yaw])
		if i + 1 < segs.size():
			p += direction(yaw) * (float(segs[i + 1][0]) - float(segs[i][0]))
	return out


## Point and direction on a course track at distance d. Straight where the obstacles are, a curve at the corners.
static func track_point(course_id: String, d: float) -> Array:
	var c := _corners(course_id)
	for i in range(1, c.size()):
		var at: float = c[i][0]
		if absf(d - at) < CORNER:
			var t := (d - at + CORNER) / (2.0 * CORNER)
			var a: Vector2 = c[i][1] - direction(c[i - 1][2]) * CORNER
			var b: Vector2 = c[i][1] + direction(c[i][2]) * CORNER
			var p: Vector2 = a.lerp(c[i][1], t).lerp(c[i][1].lerp(b, t), t)
			return [p, lerpf(c[i - 1][2], c[i][2], t)]
	var last: Array = c[0]
	for e in c:
		if d >= e[0]:
			last = e
	return [last[1] + direction(last[2]) * (d - float(last[0])), last[2]]


## Every straight walk and ride line, for keeping plants off it: [from, to, half width].
static func clear_lines() -> Array:
	var out := []
	for place in ROUTE:
		var pts := route(SPOT[place], place, place, SPOT[place])
		for i in pts.size() - 1:
			out.append([pts[i], pts[i + 1], 3.0])
	for id in TRACK_START:
		var c := _corners(id)
		for i in c.size():
			var end: float = c[i + 1][0] if i + 1 < c.size() else float(Catalog.COURSES[id]["finish"]) + 4.0
			out.append([c[i][1] - direction(c[i][2]) * 4.0, c[i][1] + direction(c[i][2]) * (end - float(c[i][0])), 8.0])
	return out
