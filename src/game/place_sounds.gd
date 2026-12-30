extends Node
## The sounds of the place (FR-020 AC-1, AC-2, AC-8): music, which fades over when a ride begins or ends, bird song everywhere, the
## chewing of the horses in their boxes, which is quieter from further away, and the hooves of the horse that is ridden or led.

const AUDIO := "res://assets/audio/%s.ogg"
const FADE_SECONDS := 1.5      # from silent to full; a walking character changes the chewing more slowly than that
const LOUD_TO := 2.0           # metres: so near the chewing is at full loudness
const HEARD_TO := 20.0         # and from here on it is silent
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


## boxed_horse: metres to the nearest horse in its box, or INF. hooves: {gait, surface}, or {} for a standing horse.
func update(rides: bool, boxed_horse: float, hooves: Dictionary, delta: float) -> void:
	_fade("Music", "music_farm", 0.0 if rides else 1.0, delta)
	_fade("Music", "music_ride", 1.0 if rides else 0.0, delta)
	_fade("SFX", "amb_birds", 1.0, delta)
	_fade("SFX", "amb_stall", chewing(boxed_horse), delta)
	_step(hooves)


## FR-020 AC-8: how loud chewing is so many metres away, 0 to 1: 69 % at 5 m, 31 % at 10 m, 8 % at 15 m.
static func chewing(distance: float) -> float:
	return pow(clampf((HEARD_TO - distance) / (HEARD_TO - LOUD_TO), 0.0, 1.0), 2.0)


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


## Brings the loop of a file closer to a loudness (0 to 1). A silent one is not played.
func _fade(bus: String, file: String, loudness: float, delta: float) -> void:
	if loudness < SILENT:
		loudness = 0.0
	if not _loops.has(file):
		if loudness == 0.0:
			return
		var new := AudioStreamPlayer.new()
		new.bus = bus
		new.volume_db = linear_to_db(SILENT)
		add_child(new)
		_loop(new, file)
		_loops[file] = new
	var p: AudioStreamPlayer = _loops[file]
	var gain := move_toward(db_to_linear(p.volume_db), loudness, delta / FADE_SECONDS)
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
