extends "res://tests/acceptance/game/suite.gd"
## FR-020 AC-6 and AC-7: the finished .ogg files of ambience and music, measured. Where a sound comes from (AC-5) is in
## static/recordings.test.mjs; whether it is pleasant only the user can say (NFR-015).

const Sound = preload("res://tests/acceptance/game/sound.gd")
const AUDIO := "res://assets/audio/"
const SHARE := 0.35
const QUIET := -20.0            # dB
const RATE := 44100.0


func define() -> void:
	test("FR-020 / AC-6, AC-7: the measuring itself is right on made-up tones, noise and loops", "t_measuring", false)
	test("FR-020 / AC-6: bird song and stable sounds last at least 30 s and no third of an octave above 2 kHz holds over 35 % of the energy", "t_ambience", false)
	test("FR-020 / AC-7: music and ambience begin again without an audible join, and each piece of music lasts at least 60 s", "t_joins", false)


func _files(kinds: Array) -> Array:
	return Array(DirAccess.get_files_at(AUDIO)).filter(func(f): return f.ends_with(".ogg") and kinds.any(func(k): return f.begins_with(k)))


# ---------------------------------------------------------------- signals whose answer is known

func _made(seconds: float, at: Callable) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in int(seconds * RATE):
		out.append(at.call(i / RATE))
	return out


func _band(what: String, frames: PackedVector2Array, share: float, near: float, rate := RATE) -> void:
	var got: Dictionary = Sound.new().high_band(frames, rate)
	expect_near(got["share"], share, near, "%s: the strongest third of an octave" % what)


func _join(what: String, frames: PackedVector2Array, good: bool) -> void:
	var j := Sound.join(frames, RATE)
	expect((j["jump"] <= j["allowed"] and j["level"] >= QUIET) == good, "%s should %s: %s" % [what, "pass" if good else "fail", j])


func t_measuring():
	var tone := func(hz: float, loud: float, t: float) -> float: return loud * sin(TAU * hz * t)
	# Energy goes with the square of the loudness: 0.4 against 0.3 is 64 %.
	_band("3 kHz and 500 Hz", _made(2.0, func(t): return Vector2.ONE * (tone.call(3000.0, 0.4, t) + tone.call(500.0, 0.3, t))), 0.64, 0.01)
	_band("a tone only on the left", _made(2.0, func(t): return Vector2(tone.call(4000.0, 0.3, t), tone.call(300.0, 0.3, t))), 0.5, 0.01)
	_band("left and right against each other", _made(2.0, func(t): return Vector2(1, -1) * tone.call(2500.0, 0.3, t)), 1.0, 0.01)
	_band("one tone at 1.5 kHz", _made(2.0, func(t): return Vector2.ONE * tone.call(1500.0, 0.3, t)), 0.0, 0.01)
	_band("a tone on the border of two usual bands (2239 Hz)", _made(2.0, func(t): return Vector2.ONE * (tone.call(2239.0, 0.3, t) + tone.call(200.0, 0.3, t))), 0.5, 0.01)
	_band("two tones an octave apart", _made(2.0, func(t): return Vector2.ONE * (tone.call(3000.0, 0.3, t) + tone.call(6000.0, 0.3, t))), 0.5, 0.01)
	# One short chirp: where it stands in the file makes no difference.
	for at in [0.31, 0.5, 1.017]:
		_band("a chirp at %s s" % at, _made(2.0, func(t): return Vector2.ONE * (tone.call(4000.0, 0.5, t) if absf(t - at) < 0.05 else tone.call(400.0, 0.1, t))), 0.0125 / (0.0125 + 0.0095), 0.03)
	# White noise has the same energy in every Hz: the widest third of an octave ends at the top, 1 - 1/2^(1/3) of all.
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var noise := _made(3.0, func(_t): return Vector2(dice.randf_range(-0.3, 0.3), dice.randf_range(-0.3, 0.3)))
	_band("white noise", noise, 1.0 - 1.0 / Sound.THIRD, 0.02)
	expect_near(Sound.loudness(_made(1.0, func(t): return Vector2.ONE * tone.call(441.0, 0.5, t))), 0.5 / sqrt(2.0), 0.001, "loudness of a tone")
	# Loops.
	_join("whole waves", _made(2.0, func(t): return Vector2.ONE * tone.call(220.0, 0.3, t)), true)
	_join("a wave cut at its top", _made(2.0 + 0.25 / 220.0, func(t): return Vector2.ONE * tone.call(220.0, 0.3, t)), false)
	_join("the same only on the right", _made(2.0 + 0.25 / 220.0, func(t): return Vector2(tone.call(1000.0, 0.0, t), tone.call(220.0, 0.3, t))), false)
	_join("noise", noise, true)
	_join("a fade out and in", _made(4.0, func(t): return Vector2.ONE * tone.call(220.0, 0.3, t) * minf(1.0, minf(t, 4.0 - t))), false)
	_join("40 ms of silence at the end", _made(2.0, func(t): return Vector2.ONE * tone.call(220.0, 0.3, t) * float(t < 1.96)), true)
	_join("silence of 60 ms on both sides", _made(2.0, func(t): return Vector2.ONE * tone.call(220.0, 0.3, t) * float(t > 0.06 and t < 1.94)), false)
	# The way from a file to its samples: the decoder gives every sample once, and the loop goes on with the first one.
	for f in _files([""]):
		var s := Sound.read(AUDIO + f)
		var n: int = s["frames"].size()
		if not expect(n > 1000 and absf(n / s["rate"] - audio_length(AUDIO + f)) < 0.05, "%s: %d samples at %d Hz, the file lasts %.2f s" % [f, n, s["rate"], audio_length(AUDIO + f)]):
			continue
		expect(s["repeats"], "%s: played in a loop, its first samples do not come again" % f)
	return done()


# ---------------------------------------------------------------- the files of the game

func t_ambience():
	var files := _files(["amb"])
	if not expect(files.size() >= 2, "bird song and stable sounds expected (amb_*.ogg), found %s" % [files]):
		return done()
	for f in files:
		var s := Sound.read(AUDIO + f)
		var seconds: float = s["frames"].size() / maxf(1.0, s["rate"])
		expect(seconds >= 30.0, "%s lasts %.1f s, at least 30 needed" % [f, seconds])
		var high: Dictionary = Sound.new().high_band(s["frames"], s["rate"])
		expect(high["share"] <= SHARE, "%s: %.0f %% of its energy is between %.0f and %.0f Hz, at most 35 allowed (a piercing tone)" % [f, 100.0 * high["share"], high["from"], high["from"] * Sound.THIRD])
	return done()


func t_joins():
	var files := _files(["amb", "music"])
	expect(_files(["music"]).size() >= 1 and _files(["amb"]).size() >= 2, "music and two kinds of ambience expected, found %s" % [files])
	for f in files:
		var s := Sound.read(AUDIO + f)
		if not expect(s["frames"].size() > 1000, "%s cannot be read" % f):
			continue
		var seconds: float = s["frames"].size() / s["rate"]
		expect(seconds >= (60.0 if f.begins_with("music") else 30.0), "%s lasts %.1f s, too short" % [f, seconds])
		var played := load(AUDIO + f)
		expect(played is AudioStreamOggVorbis and played.loop_offset == 0.0, "%s: the loop does not begin at the first sample" % f)
		var j := Sound.join(s["frames"], s["rate"])
		expect(j["jump"] <= j["allowed"], "%s clicks where it begins again: a jump of %.5f, at most %.5f nearby" % [f, j["jump"], j["allowed"]])
		expect(j["level"] >= QUIET, "%s has a hole where it begins again: %.0f dB against the whole file, -20 allowed" % [f, j["level"]])
	return done()
