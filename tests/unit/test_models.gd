extends RefCounted
## The horse and the character without the rest of the world: the clips made in the project, hooves on the ground, a
## paused game, and the colours of all eight faces (FR-030, FR-031).

const Horse = preload("res://src/game/horse.gd")
const Person = preload("res://src/game/person.gd")
const Catalog = preload("res://src/core/catalog.gd")


func _horse(t, type: String) -> Node3D:
	var h := Horse.new()
	h.setup(type)
	t.root.add_child(h)
	h.set_coat("bay")
	return h


func _lowest_hoof(h: Node3D) -> float:
	var low := INF
	for b in Horse.HOOVES:
		for p: Vector3 in Horse._soles[b]:
			low = minf(low, (h.bone(b) * p).y)
	return low


func test_the_library_has_the_two_clips_made_here_and_no_harsh_one(t) -> void:
	var h := _horse(t, "horse")
	var names := Array(Horse._library.get_animation_list()).map(func(n): return String(n))
	for n in ["Trot", "LieDown", "Walk", "Gallop", "Gallop_Jump", "Idle", "Eating"]:
		t.check(names.has(n), "clip %s" % n)
	t.check(names.filter(func(n): return n.begins_with("Death") or n.begins_with("Attack") or n.contains("Hit")).is_empty(),
		"harsh clips are left out at import (%s)" % [names])
	h.free()


func test_no_hoof_goes_into_the_ground_in_any_gait(t) -> void:
	for type in ["horse", "pony"]:
		var h := _horse(t, type)
		for g in {"walk": 1.6, "trot": 3.5, "canter": 6.0}:
			h.gait = g
			h.speed = {"walk": 1.6, "trot": 3.5, "canter": 6.0}[g]
			var low := INF
			for i in 80:
				h.update(1.0 / 60.0)
				low = minf(low, _lowest_hoof(h))
			t.check(low > -0.002, "%s in %s: a hoof is %.1f cm in the ground" % [type, g, -low * 100.0])
		h.free()


## GATE-2: a strap of the bridle once ran through the head to the neck and hung in the air when the neck moved, and the reins
## started on the wrong sides of the mouth.
func test_the_bridle_stays_on_the_head_and_each_bit_on_its_side(t) -> void:
	for type in ["horse", "pony"]:
		var h := _horse(t, type)
		var tack = load("res://src/game/tack.gd").new()
		tack.setup(h)
		var far := 0.0
		var bridle: Mesh = tack._meshes["Bridle"]
		for s in bridle.get_surface_count():
			for v: Vector3 in bridle.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				far = maxf(far, Vector2(v.x, v.z).length())
		t.check(far < 0.6, "%s: no strap is far from the middle of the head (%.2f)" % [type, far])
		var head: Transform3D = h.skeleton.get_bone_global_rest(h.skeleton.find_bone("Head"))
		var bits: Array = tack._meshes["Bit"].map(func(b): return (head * (b as Vector3)).x)
		t.check(bits[0] > 0.05 and bits[1] < -0.05, "%s: the left bit is on the left, the right one on the right (%s)" % [type, bits])
		t.check(tack._ray(Vector3(50, 50, 0), Vector3.UP, true) == 0.0, "a ray that meets nothing gives no endless strap (CODE-34)")
		h.free()


func test_a_paused_game_holds_the_pose(t) -> void:
	var h := _horse(t, "horse")
	h.gait = "trot"
	h.speed = 3.5
	h.update(0.3)
	var before: Transform3D = h.bone("FF.L")
	h.update(0.0)
	t.check(h.bone("FF.L") == before, "delta 0 moves nothing")
	h.free()


func test_every_face_gives_its_own_skin_and_hair_tone(t) -> void:
	for f in Catalog.FACES:
		var svg := FileAccess.get_file_as_string("res://assets/ui/faces/girl_%s.svg" % f["id"])
		for part in [["circle", Person.SKIN[f["skin"]]], ["path", Person.HAIR[f["hair"]]]]:
			var m := RegEx.create_from_string("<%s[^>]*fill=\"(#[0-9a-fA-F]{6})\"" % part[0]).search(svg)
			var want := Color.html(m.get_string(1))
			var have: Color = part[1]
			var off := Vector3(have.r - want.r, have.g - want.g, have.b - want.b).length()
			t.check(off < 0.3, "%s: %s is %s, on the picture %s" % [f["id"], part[0], have.to_html(false), want.to_html(false)])
