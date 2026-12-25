extends RefCounted
## The hoof files have the parts src/game/place_sounds.gd plays (FR-020 AC-1): each part begins again where it is said to, so that
## the gait goes on evenly, and each gait has its own beats.

const PlaceSounds = preload("res://src/game/place_sounds.gd")
const STEP := 0.01             # seconds of one value of the loudness curve
const STRIDE := {"walk": 0.96, "trot": 0.64, "canter": 0.54}
const BEATS := {"walk": 4, "trot": 2, "canter": 3}


## Loudness of a file, one value for every STEP.
func _curve(path: String) -> PackedFloat32Array:
	var s := AudioStreamOggVorbis.load_from_file(ProjectSettings.globalize_path(path))
	var rate: float = s.packet_sequence.sampling_rate
	var p := s.instantiate_playback()
	p.start(0.0)
	var out := PackedFloat32Array()
	var n := int(rate * STEP)
	for i in int(s.get_length() / STEP):
		var sum := 0.0
		for f in p.mix_audio(AudioServer.get_mix_rate() / rate, n):
			sum += f.length_squared()
		out.append(sqrt(sum / n))
	return out


func _alike(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var ab := 0.0
	var aa := 0.0
	var bb := 0.0
	for i in a.size():
		ab += a[i] * b[i]
		aa += a[i] * a[i]
		bb += b[i] * b[i]
	return ab / sqrt(maxf(aa * bb, 1e-12))


func test_every_gait_goes_on_evenly(t) -> void:
	for surface in ["grass", "sand", "wood"]:
		var c := _curve(PlaceSounds.AUDIO % ("hoof_" + surface))
		for gait in PlaceSounds.PARTS:
			var part: Dictionary = PlaceSounds.PARTS[gait]
			var from := roundi(part["from"] / STEP)
			var again := roundi((part["from"] + part["seconds"]) / STEP)
			var same := _alike(c.slice(from, from + 50), c.slice(again, again + 50))
			t.check(same > 0.97, "%s, %s: after the part its beginning comes again (%.2f)" % [surface, gait, same])
			t.check(is_zero_approx(fmod(part["seconds"] / STRIDE[gait] + 0.001, 1.0) - 0.001), "%s: whole strides" % gait)
			var beats := _beats(c.slice(from, again), STRIDE[gait])
			t.check(beats == BEATS[gait], "%s, %s: %d beats in a stride" % [surface, gait, beats])


## CODE-37, CODE-38: which place of the file is played next.
func test_the_sound_stays_in_the_part_of_the_gait(t) -> void:
	for gait in PlaceSounds.PARTS:
		var part: Dictionary = PlaceSounds.PARTS[gait]
		var from: float = part["from"]
		var seconds: float = part["seconds"]
		for into in [0.0, 0.5, seconds - 0.01]:
			t.check(PlaceSounds.place_in(part, from + into) == from + into, "%s: %.2f s into the part nothing jumps" % [gait, into])
		for late in [0.0, 0.02, 0.5]:
			var to := PlaceSounds.place_in(part, from + seconds + late)
			t.check(absf(to - from - late) < 0.001, "%s: %.2f s after its end it goes on %.2f s after its beginning (%.2f)" % [gait, late, late, to - from])
		for at in [0.0, 5.0, 15.0, 28.9]:      # also after a long stall, when the file has begun again from its start
			var to := PlaceSounds.place_in(part, at)
			t.check(to >= from and to < from + seconds, "%s: from %.1f s it comes back into the part (%.2f)" % [gait, at, to])


## The real player goes back into the part when it has ended, and when the file has begun again from its start in a canter.
func test_the_player_comes_back_into_the_part(t) -> void:
	for case in [["walk", 9.7], ["trot", 19.3], ["canter", 28.45], ["canter", 2.0]]:
		var gait: String = case[0]
		var part: Dictionary = PlaceSounds.PARTS[gait]
		var inside := func(at: float) -> bool: return at >= part["from"] and at < part["from"] + part["seconds"]
		var sounds := PlaceSounds.new()
		t.root.add_child(sounds)
		sounds._step({"gait": gait, "surface": "grass"})
		t.check(_wait(sounds, inside), "%s begins in its part (%.2f)" % [gait, sounds._hooves.get_playback_position()])
		sounds._step({"gait": gait, "surface": "grass"})
		sounds._hooves.seek(case[1])
		t.check(_wait(sounds, func(at): return absf(at - case[1]) < 0.3), "%s: the player is taken to %.2f s" % [gait, case[1]])
		sounds._step({"gait": gait, "surface": "grass"})
		t.check(_wait(sounds, inside), "%s: from %.2f s it comes back into its part (%.2f)" % [gait, case[1], sounds._hooves.get_playback_position()])
		t.root.remove_child(sounds)
		sounds.free()


## Waits until the player, which runs in a thread of its own, is at a place.
func _wait(sounds: Node, there: Callable) -> bool:
	for i in 100:
		if there.call(sounds._hooves.get_playback_position()):
			return true
		OS.delay_msec(10)
	return false


## How many beats an average stride has: tops of its loudness, all strides laid over each other.
func _beats(c: PackedFloat32Array, stride: float) -> int:
	var n := roundi(stride / STEP)
	var mean := PackedFloat32Array()
	mean.resize(n)
	for i in c.size():
		mean[roundi(fmod(i * STEP, stride) / STEP) % n] += c[i]
	var most := Array(mean).max() as float
	var count := 0
	for i in n:
		var here := mean[i]
		var top := true
		for k in range(1, 7):      # nothing louder within 60 ms
			top = top and here >= mean[posmod(i - k, n)] and here > mean[(i + k) % n]
		count += int(top and here > 0.58 * most)
	return count
