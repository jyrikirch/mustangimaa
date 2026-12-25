extends Node
## The sounds of the place (FR-020 AC-1, AC-2): music and ambience, which fade over into each other when the place changes,
## and the hooves of the horse that is ridden or led.

const AUDIO := "res://assets/audio/%s.ogg"
const FADE_SECONDS := 1.5
const SILENT := 0.001          # as loud as nothing (-60 dB)
const HOOF_PITCH := {"walk": 0.8, "trot": 1.1, "canter": 1.4}

var _loops := {}               # file name -> its player, for music and ambience that can be heard now
var _hooves := AudioStreamPlayer.new()
var _hoof_file := ""


func _ready() -> void:
	_hooves.bus = "SFX"
	add_child(_hooves)


## place: stall, paddock, arena, meadow, ride or start. hooves: {gait, surface}, or {} for a standing horse.
func update(place: String, hooves: Dictionary, delta: float) -> void:
	_fade("Music", "music_ride" if place == "ride" else "music_farm", delta)
	_fade("SFX", "amb_stall" if place == "stall" else "amb_birds", delta)
	if hooves.is_empty():
		_hooves.stop()
		_hoof_file = ""
		return
	var file: String = "hoof_" + hooves["surface"]
	if file != _hoof_file:
		_hoof_file = file
		_loop(_hooves, file)
	_hooves.pitch_scale = HOOF_PITCH[hooves["gait"]]


## Brings the wanted loop of a bus up to full loudness and all others of that kind down to silence.
func _fade(bus: String, wanted: String, delta: float) -> void:
	if not _loops.has(wanted):
		var p := AudioStreamPlayer.new()
		p.bus = bus
		p.volume_db = linear_to_db(SILENT)
		add_child(p)
		_loop(p, wanted)
		_loops[wanted] = p
	for file in _loops.keys():
		var p: AudioStreamPlayer = _loops[file]
		if p.bus != bus:
			continue
		var gain := move_toward(db_to_linear(p.volume_db), 1.0 if file == wanted else 0.0, delta / FADE_SECONDS)
		if gain <= 0.0:
			p.queue_free()
			_loops.erase(file)
		else:
			p.volume_db = linear_to_db(maxf(gain, SILENT))


func _loop(p: AudioStreamPlayer, file: String) -> void:
	var stream: AudioStreamOggVorbis = load(AUDIO % file)
	stream.loop = true
	p.stream = stream
	p.play()
