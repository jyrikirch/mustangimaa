extends RefCounted
## Measures sound files for FR-020 AC-6 and AC-7: their samples as the game plays them, the strongest third of an octave
## above 2 kHz and the join of a loop. It needs no sound card. suites/test_fr020_recordings.gd first tries all of it on made-up
## signals whose answer is known.

const N := 2048                 # one block of the frequency analysis: 22 Hz apart at 44.1 kHz
const BITS := 11
const LEAD := 2                 # AudioStreamPlayback.mix_audio puts two empty samples before the first one
const SEARCH := 1024            # how much longer than played once a file may be, in samples
const SAME := 512               # so many of the first samples must come again
const HIGH := 2000.0
const THIRD := 1.2599210499     # a third of an octave: 2 ^ (1/3)
const AROUND := 0.1             # seconds around the join

var _frames := PackedVector2Array()
var _place := PackedInt32Array()
var _turn := PackedVector2Array()
var _window := PackedFloat32Array()
var _sums := []


## {frames: left and right of every sample, rate, repeats}. The game's own Vorbis decoder makes them, one step of its clock per
## sample, so nothing is resampled. Played once, the decoder leaves out a few of the last samples. So the file is played in a loop
## and ends where the first samples come again; repeats is false when they never do.
static func read(path: String) -> Dictionary:
	var s := AudioStreamOggVorbis.load_from_file(ProjectSettings.globalize_path(path))
	if s == null:
		return {"frames": PackedVector2Array(), "rate": 0.0, "repeats": false}
	var rate: float = s.packet_sequence.sampling_rate
	s.loop = false
	var about := _play(s, rate, int(ceil((s.get_length() + 1.0) * rate))).size()
	s.loop = true
	var twice := _play(s, rate, about + SEARCH + 2 * SAME)
	var best := about
	var least := INF
	for count in range(about, about + SEARCH):
		var worst := 0.0
		for i in SAME:
			worst = maxf(worst, (twice[LEAD + i] - twice[LEAD + i + count]).abs().length())
			if worst >= least:
				break
		if worst < least:
			least = worst
			best = count
	return {"frames": twice.slice(LEAD, LEAD + best), "rate": rate, "repeats": least < 0.0005}


static func _play(s: AudioStream, rate: float, most: int) -> PackedVector2Array:
	var p := s.instantiate_playback()
	p.start(0.0)
	var out := PackedVector2Array()
	while out.size() < most:
		var got: PackedVector2Array = p.mix_audio(AudioServer.get_mix_rate() / rate, mini(4096, most - out.size()))
		if got.is_empty():
			break
		out.append_array(got)
	return out


## The strongest third of an octave above 2 kHz: {share: of the energy of the whole file, from: Hz}. The third may begin at any
## frequency from 2 kHz up, so a tone on the border of two fixed bands counts whole too.
func high_band(frames: PackedVector2Array, rate: float) -> Dictionary:
	_prepare()
	_frames = frames
	var tasks := 4
	_sums = []
	_sums.resize(tasks)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(_some_blocks, tasks, tasks, true))
	var energy := PackedFloat64Array()
	energy.resize(N / 2 + 1)
	for sum in _sums:
		for k in energy.size():
			energy[k] += sum[k]
	var all := 0.0
	for k in energy.size():
		all += energy[k]
	var best := {"share": 0.0, "from": 0.0}
	for k in range(ceili(HIGH * N / rate), N / 2 + 1):
		var part := 0.0
		for m in range(k, mini(floori(k * THIRD), N / 2) + 1):
			part += energy[m]
		if all > 0.0 and part / all > best["share"]:
			best = {"share": part / all, "from": k * rate / N}
	return best


func _prepare() -> void:
	if not _place.is_empty():
		return
	for i in N:
		var r := 0
		for bit in BITS:
			r |= (i >> bit & 1) << (BITS - 1 - bit)
		_place.append(r)
		# The squares of this window, half a block apart, add up to 1: every sample counts the same.
		_window.append(sin(PI * (i + 0.5) / N))
	for k in N / 2:
		_turn.append(Vector2.from_angle(-TAU * k / N))


func _some_blocks(task: int) -> void:
	var sum := PackedFloat64Array()
	sum.resize(N / 2 + 1)
	for block in range(task, maxi(0, (_frames.size() - N) / (N / 2) + 1), _sums.size()):
		_add_block(block * N / 2, sum)
	_sums[task] = sum


## Left and right go through one transform as the two parts of a complex number; k and N - k together hold the energy of both.
func _add_block(at: int, sum: PackedFloat64Array) -> void:
	var a := PackedVector2Array()
	a.resize(N)
	for i in N:
		var r := _place[i]
		a[i] = _frames[at + r] * _window[r]
	var half := 1
	while half < N:
		var hop := N / (2 * half)
		for k in half:
			var c := _turn[k * hop].x
			var s := _turn[k * hop].y
			for i in range(k, N, 2 * half):
				var q := a[i + half]
				var t := Vector2(q.x * c - q.y * s, q.x * s + q.y * c)
				var p := a[i]
				a[i] = p + t
				a[i + half] = p - t
		half *= 2
	sum[0] += a[0].length_squared()
	sum[N / 2] += a[N / 2].length_squared()
	for k in range(1, N / 2):
		sum[k] += a[k].length_squared() + a[N - k].length_squared()


## The join of a loop: {jump, allowed, level}. jump: from the last sample to the first; allowed: the largest step between
## neighbours in the first and the last second; level: loudness of the 100 ms around the join against the whole file, in dB.
## Left and right are looked at one by one and the worse one counts.
static func join(frames: PackedVector2Array, rate: float) -> Dictionary:
	var n := frames.size()
	var second := mini(int(rate), n)
	var most := Vector2.ZERO
	for i in range(1, second):
		most = most.max((frames[i] - frames[i - 1]).abs()).max((frames[n - i] - frames[n - i - 1]).abs())
	var step := (frames[0] - frames[n - 1]).abs()
	var out := {"jump": step.x, "allowed": most.x} if step.x - most.x >= step.y - most.y else {"jump": step.y, "allowed": most.y}
	var half := int(rate * AROUND / 2.0)
	var near := frames.slice(n - half)
	near.append_array(frames.slice(0, half))
	out["level"] = 20.0 * log(maxf(loudness(near), 1e-9) / maxf(loudness(frames), 1e-9)) / log(10.0)
	return out


static func loudness(frames: PackedVector2Array) -> float:
	var sum := 0.0
	for f in frames:
		sum += f.length_squared()
	return sqrt(sum / maxf(1.0, 2.0 * frames.size()))
