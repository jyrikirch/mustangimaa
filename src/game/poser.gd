extends RefCounted
## Poses one skeleton from clips. Time only moves in advance(), never by itself, so the game's own clock drives
## every movement. Clips that end their part fade out while the new one fades in; both keep moving.

var skeleton: Skeleton3D
var clip := ""
var phase := 0.0          # 0..1 through the current clip
var _clips := {}          # name -> {length, rot: [[bone, track]], pos: [[bone, track]], anim}
var _playing: Array = []  # oldest first: {clip, phase, weight}
var _rest_rot: Array[Quaternion] = []
var _rest_pos: Array[Vector3] = []
var _fade := 0.3


func _init(s: Skeleton3D, library: AnimationLibrary) -> void:
	skeleton = s
	for b in s.get_bone_count():
		var r := s.get_bone_rest(b)
		_rest_rot.append(r.basis.get_rotation_quaternion())
		_rest_pos.append(r.origin)
	for n in library.get_animation_list():
		add_clip(String(n), library.get_animation(n))


func add_clip(name: String, anim: Animation) -> void:
	var c := {"length": anim.length, "anim": anim, "rot": [], "pos": []}
	for t in anim.get_track_count():
		var b := skeleton.find_bone(String(anim.track_get_path(t)).get_slice(":", 1))
		if b < 0:
			continue
		match anim.track_get_type(t):
			Animation.TYPE_ROTATION_3D:
				c["rot"].append([b, t])
			Animation.TYPE_POSITION_3D:
				c["pos"].append([b, t])
	_clips[name] = c


func length(name: String) -> float:
	return _clips[name]["length"]


## Starts a clip (nothing happens when it plays already). fade: seconds of the change-over.
func play(name: String, fade := 0.3, from := 0.0) -> void:
	if clip == name:
		return
	clip = name
	phase = from
	_fade = maxf(fade, 0.001)
	_playing.append({"clip": name, "phase": from, "weight": 1.0 if _playing.is_empty() else 0.0,
		"rate": 0.0})


## Moves on by delta seconds, in which the current clip runs through cycles (a part of the whole clip). Clips that
## fade out go on at their last pace.
func advance(delta: float, cycles: float, loop := true) -> void:
	for p in _playing:
		if p["clip"] == clip and delta > 0.0:
			p["rate"] = cycles / delta
		p["phase"] += float(p["rate"]) * delta
		p["phase"] = fposmod(p["phase"], 1.0) if loop or p["clip"] != clip else clampf(p["phase"], 0.0, 1.0)
	if _playing.is_empty():
		return
	var top: Dictionary = _playing[-1]
	top["weight"] = minf(1.0, float(top["weight"]) + delta / _fade)
	phase = top["phase"]
	if top["weight"] >= 1.0:
		_playing = [top]


func set_phase(p: float) -> void:
	phase = p
	if not _playing.is_empty():
		_playing[-1]["phase"] = p


## Writes the mixed pose into the skeleton. Bones without a track stand in their rest pose.
func apply() -> void:
	var rot: Array[Quaternion] = _rest_rot.duplicate()
	var pos: Array[Vector3] = _rest_pos.duplicate()
	var first := true
	for p in _playing:
		var w: float = smoothstep(0.0, 1.0, p["weight"])
		var r2 := rot if first else _rest_rot.duplicate()
		var p2 := pos if first else _rest_pos.duplicate()
		_sample(p["clip"], p["phase"], r2, p2)
		if first:
			first = false
			continue
		for b in rot.size():
			rot[b] = rot[b].slerp(r2[b], w)
			pos[b] = pos[b].lerp(p2[b], w)
	for b in rot.size():
		skeleton.set_bone_pose_rotation(b, rot[b])
		skeleton.set_bone_pose_position(b, pos[b])


func _sample(name: String, at: float, rot: Array, pos: Array) -> void:
	var c: Dictionary = _clips[name]
	var a: Animation = c["anim"]
	var t: float = at * float(c["length"])
	for e in c["rot"]:
		rot[e[0]] = a.rotation_track_interpolate(e[1], t)
	for e in c["pos"]:
		pos[e[0]] = a.position_track_interpolate(e[1], t)


## Turns a bone (and what hangs on it) by q, given in the skeleton's directions.
static func turn(s: Skeleton3D, bone: int, q: Quaternion) -> void:
	var parent := s.get_bone_parent(bone)
	var pg := s.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
	s.set_bone_pose_rotation(bone, (pg.inverse() * q * pg) * s.get_bone_pose_rotation(bone))


## Turns a bone so that its child lies in direction dir (skeleton directions).
static func aim(s: Skeleton3D, bone: int, child: int, dir: Vector3) -> void:
	var g := s.get_bone_global_pose(bone).origin
	var now := (s.get_bone_global_pose(child).origin - g).normalized()
	turn(s, bone, Quaternion(now, dir.normalized()))


## Puts a bone at a place in the skeleton, whatever it hangs on.
static func place(s: Skeleton3D, bone: int, at: Vector3) -> void:
	var parent := s.get_bone_parent(bone)
	s.set_bone_pose_position(bone, s.get_bone_global_pose(parent).affine_inverse() * at if parent >= 0 else at)


## Bends a two-bone chain (upper, lower with the given lengths) so that its end comes to target; the joint points to
## pole. Too far targets are reached for with a straight chain.
static func bend(s: Skeleton3D, upper: int, lower: int, lengths: Vector2, target: Vector3, pole: Vector3) -> Vector3:
	var root := s.get_bone_global_pose(upper).origin
	var to := target - root
	var d := clampf(to.length(), absf(lengths.x - lengths.y) + 0.001, lengths.x + lengths.y - 0.001)
	var dir := to.normalized()
	var side := (pole - dir * pole.dot(dir)).normalized()
	var ca := clampf((lengths.x * lengths.x + d * d - lengths.y * lengths.y) / (2.0 * lengths.x * d), -1.0, 1.0)
	var knee := root + dir * lengths.x * ca + side * lengths.x * sqrt(1.0 - ca * ca)
	aim(s, upper, lower, knee - root)
	var end := root + dir * d
	var g := s.get_bone_global_pose(lower)
	turn(s, lower, Quaternion(g.basis.y.normalized(), (end - knee).normalized()))
	return end
