extends Node
## The sounds of the place (FR-020 AC-1, AC-2): music and ambience, which fade over into each other when the place changes,
## and the hooves of the horse that is ridden or led.

const AUDIO := "res://assets/audio/%s.ogg"
const FADE_SECONDS := 1.5
const SILENT := 0.001          # as loud as nothing (-60 dB)

## A hoof file has a part for every gait, because a horse does not only step faster: it walks in four beats, trots in two and
## canters in three. from, seconds: the part that is repeated; after it its beginning comes once more, so a jump back that is a
## frame late is not heard. pitch: hooves that hit harder ring a little higher. Made by tools/audio/cut_recordings.mjs (GAITS).
const PARTS := {
	"walk": {"from": 0.0, "seconds": 9.6, "pitch": 1.0},
	"trot": {"from": 10.2, "seconds": 8.96, "pitch": 1.03},
	"canter": {"from": 19.76, "seconds": 8.64, "pitch": 1.06},
}

var _loops := {}               # file name -> its player, for music and ambience that can be heard now
var _hooves := AudioStreamPlayer.new()
var _hoof_now := ""            # file and gait
var _arrived := false          # the player has been heard of inside the part since the last jump


func _ready() -> void:
	_hooves.bus = "SFX"
	add_child(_hooves)


## place: stall, paddock, arena, meadow, ride or start. hooves: {gait, surface}, or {} for a standing horse.
func update(place: String, hooves: Dictionary, delta: float) -> void:
	_fade("Music", "music_ride" if place == "ride" else "music_farm", delta)
	_fade("SFX", "amb_stall" if place == "stall" else "amb_birds", delta)
	_step(hooves)


func _step(hooves: Dictionary) -> void:
	if hooves.is_empty():
		_hooves.stop()
		_hoof_now = ""
		return
	var part: Dictionary = PARTS[hooves["gait"]]
	var now := "%s %s" % [hooves["surface"], hooves["gait"]]
	if now != _hoof_now:
		_hoof_now = now
		_hooves.pitch_scale = part["pitch"]
		_loop(_hooves, "hoof_" + hooves["surface"], part["from"])
		_arrived = false
		return
	var at := _hooves.get_playback_position()
	var to := place_in(part, at)
	if to == at:
		_arrived = true
	elif _arrived or at > part["from"]:      # just after a jump the player may still tell its old place, before the part
		_hooves.seek(to)
		_arrived = false


## Where in the file the sound of a part goes on: at the same place when that is inside the part, otherwise inside it, whole
## parts away. Before the part means that the file has ended and begun again from its start, with another gait (CODE-37).
static func place_in(part: Dictionary, at: float) -> float:
	var into: float = at - part["from"]
	return at if into >= 0.0 and into < part["seconds"] else part["from"] + fposmod(into, part["seconds"])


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


func _loop(p: AudioStreamPlayer, file: String, from := 0.0) -> void:
	var stream: AudioStreamOggVorbis = load(AUDIO % file)
	stream.loop = true
	p.stream = stream
	p.play(from)
