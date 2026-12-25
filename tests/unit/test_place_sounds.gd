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
