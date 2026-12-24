extends RefCounted
## The farm's plan (src/game/farm_map.gd) and the graphics levels: pure data that the 3D parts rely on.

const Map = preload("res://src/game/farm_map.gd")
const Catalog = preload("res://src/core/catalog.gd")
const Quality = preload("res://src/game/quality.gd")
const RideView = preload("res://src/game/ride_view.gd")
const Riding = preload("res://src/core/riding.gd")


func test_every_place_holds_its_own_spots(t) -> void:
	for place in Map.SPOT:
		t.check(Map.place_at(Map.SPOT[place]) == place, "the player's spot lies in %s" % place)
	for place in Map.HORSE_SPOT:
		t.check(Map.place_at(Map.HORSE_SPOT[place]) == place, "the horse's spot lies in %s" % place)
		t.check(Map.HORSE_SPOT[place].distance_to(Map.SPOT[place]) > 1.5, "horse and player do not stand in each other")


func test_both_tracks_stay_in_their_place_without_a_jerk(t) -> void:
	for id in Catalog.COURSES:
		var zone: Rect2 = Map.ZONES[Catalog.COURSES[id]["location"]]
		var last := Map.track_point(id, 0.0)
		for i in range(1, int(Catalog.COURSES[id]["finish"]) * 10 + 1):
			var now := Map.track_point(id, i * 0.1)
			if not zone.has_point(now[0]) or last[0].distance_to(now[0]) > 0.11 or absf(now[1] - last[1]) > 2.0:
				t.check(false, "%s jumps or leaves its place at %.1f m" % [id, i * 0.1])
				break
			last = now


func test_the_meadow_turn_goes_the_way_the_logic_turns(t) -> void:
	# The logic's heading grows to the right; on the map the horse must then turn right too.
	var before := Map.direction(Map.track_point("meadow", 20.0)[1])
	var after := Map.direction(Map.track_point("meadow", 80.0)[1])
	t.check(before.cross(after) > 0.9, "the meadow turn is a right turn")


func test_obstacles_stand_on_straight_ground(t) -> void:
	for id in Catalog.COURSES:
		for seg in Catalog.COURSES[id]["segments"].slice(1):
			for d in Catalog.COURSES[id]["obstacles"]:
				t.check(absf(float(d) - float(seg[0])) > Map.CORNER + RideView.HOLD_FROM, "%s: obstacle at %s is clear of the turn" % [id, d])


func test_a_long_trip_shows_leaving_and_arriving(t) -> void:
	t.check(Map.trip_distance(10.0, 0.5) == 5.0, "a short trip is walked as it is")
	t.check(Map.trip_distance(80.0, 0.0) == 0.0 and Map.trip_distance(80.0, 1.0) == 80.0, "a long one begins and ends at its ends")
	t.check(Map.trip_distance(80.0, 0.49) < 7.0 and Map.trip_distance(80.0, 0.51) > 73.0, "and leaves out the middle")


func test_the_view_knows_where_the_logic_stops_a_refusing_horse(t) -> void:
	t.check(RideView.LOGIC_STOP == Riding.REFUSE_BEFORE, "ride_view.gd and riding.gd agree")


func test_every_graphics_level_is_defined_and_never_worse_than_the_one_below(t) -> void:
	t.check(Quality.LEVELS.keys() == Catalog.GRAPHICS, "the levels are those of the settings")
	for i in Catalog.GRAPHICS.size() - 1:
		var a: Dictionary = Quality.LEVELS[Catalog.GRAPHICS[i]]
		var b: Dictionary = Quality.LEVELS[Catalog.GRAPHICS[i + 1]]
		for k in a:
			t.check(b[k] >= a[k], "%s: %s is not below %s" % [k, Catalog.GRAPHICS[i + 1], Catalog.GRAPHICS[i]])
