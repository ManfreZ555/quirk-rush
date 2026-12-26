extends Node
## Música y efectos. Los avisos de las reglas se traducen aquí a sonidos.

const VOICES: int = 14
const GAP_MS: int = 50   ## Un mismo efecto no se repite antes de este tiempo.
const EVENT_SOUND: Dictionary[StringName, StringName] = {
	&"swing": &"swing", &"coin": &"coin", &"core": &"good", &"chain": &"zap", &"zap": &"zap", &"ice": &"ice", &"frost": &"ice", &"shatter": &"ice",
	&"boom": &"boom", &"slam": &"slam", &"quake": &"slam", &"beam": &"beam", &"break": &"break", &"door": &"door", &"pickup": &"good", &"revive": &"good",
	&"over": &"over", &"overoff": &"off", &"control": &"good", &"strain": &"strain", &"dodge": &"ting", &"counter": &"counter", &"block": &"block",
	&"guardbreak": &"break", &"guardup": &"block", &"blink": &"smoke", &"rescue": &"good", &"rank": &"rank", &"lance": &"ice", &"spike": &"ice",
	&"yield": &"crowd", &"ko": &"crowd", &"denied": &"no", &"assist": &"door", &"bubble": &"blip", &"gale": &"smoke", &"halo": &"good", &"splat": &"slam", &"stasis": &"off", &"overtime": &"hurt", &"steam": &"smoke", &"toll": &"off", &"settled": &"good",
}
const HEAVY_HIT: int = 30       ## Daño a partir del cual un golpe suena con más cuerpo.
const HURT_GAIN: float = -7.0
const EVENT_HIT: Dictionary[StringName, StringName] = {
	&"punch": &"hit_punch", &"dash": &"hit_dash", &"charge": &"hit_dash", &"special": &"hit_dash", &"ult": &"hit_power",
	&"shock": &"hit_power", &"rage": &"hit_power", &"yield": &"hit_impact", &"ko": &"hit_impact", &"control": &"hit_power", &"counter": &"hit_impact",
}
const SAMPLES: Dictionary[StringName, AudioStream] = {
	&"beam": preload("res://assets/audio/beam.wav"), &"blip": preload("res://assets/audio/blip.wav"), &"block": preload("res://assets/audio/block.wav"),
	&"boom": preload("res://assets/audio/boom.wav"), &"break": preload("res://assets/audio/break.wav"), &"coin": preload("res://assets/audio/coin.wav"),
	&"counter": preload("res://assets/audio/counter.wav"), &"crowd": preload("res://assets/audio/crowd.wav"), &"door": preload("res://assets/audio/door.wav"),
	&"good": preload("res://assets/audio/good.wav"), &"ice": preload("res://assets/audio/ice.wav"), &"no": preload("res://assets/audio/no.wav"),
	&"off": preload("res://assets/audio/off.wav"), &"over": preload("res://assets/audio/over.wav"), &"rank": preload("res://assets/audio/rank.wav"),
	&"slam": preload("res://assets/audio/slam.wav"), &"smoke": preload("res://assets/audio/smoke.wav"), &"strain": preload("res://assets/audio/strain.wav"),
	&"swing": preload("res://assets/audio/swing.wav"), &"ting": preload("res://assets/audio/ting.wav"), &"zap": preload("res://assets/audio/zap.wav"),
	&"hit_dash": preload("res://assets/audio/hit_dash.mp3"), &"hit_impact": preload("res://assets/audio/hit_impact.mp3"),
	&"hit_power": preload("res://assets/audio/hit_power.mp3"), &"hit_punch": preload("res://assets/audio/hit_punch.mp3"), &"hurt": preload("res://assets/audio/hurt.wav"),
}

var _voices: Array[AudioStreamPlayer] = []
var _next: int = 0
var _last: Dictionary[StringName, int] = {}
var _music := AudioStreamPlayer.new()
var _calm: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i: int in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.bus = &"Efectos"
		add_child(voice)
		_voices.append(voice)
	_music.stream = preload("res://assets/audio/music.mp3")
	(_music.stream as AudioStreamMP3).loop = true
	_music.bus = &"Musica"
	add_child(_music)
	Save.options_changed.connect(apply_options)
	apply_options()


func play(id: StringName, step: int = 0) -> void:
	_play_as(id, id, pow(1.19, step) if id == &"rank" else 1.0)


## `group` decide qué sonidos se pisan entre sí: un remate no calla a un golpe flojo.
func _play_as(id: StringName, group: StringName, pitch: float = 1.0, louder: float = 0.0) -> void:
	var now: int = Time.get_ticks_msec()
	if Save.data.options.muted or now - _last.get(group, -GAP_MS) < GAP_MS:
		return
	_last[group] = now
	var voice: AudioStreamPlayer = _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = SAMPLES[id]
	voice.volume_db = (HURT_GAIN if id == &"hurt" else Atlas.GAIN[id]) + louder
	voice.pitch_scale = pitch
	voice.play()


func play_events(events: Array[Sim.Event]) -> void:
	_play_blows(events)
	for e: Sim.Event in events:
		if EVENT_HIT.has(e.kind) and e.src != &"burn":
			play(EVENT_HIT[e.kind])
		if EVENT_SOUND.has(e.kind):
			play(EVENT_SOUND[e.kind], e.n)


## De los golpes que caen a la vez suena el más fuerte de cada clase, con el tono algo cambiado.
func _play_blows(events: Array[Sim.Event]) -> void:
	var strongest: int = 0
	var fallen: bool = false
	var hurt: bool = false
	for e: Sim.Event in events:
		if e.kind == &"hit" and e.src != &"burn":
			strongest = maxi(strongest, e.n)
		fallen = fallen or e.kind == &"death"
		hurt = hurt or e.kind == &"hurt"
	var sway: float = randf_range(0.94, 1.06)
	if strongest >= HEAVY_HIT:
		_play_as(&"hit_impact", &"heavy", 0.86 * sway)
		_play_as(&"slam", &"heavy_body", 1.15 * sway, -7.0)
	elif strongest > 0:
		_play_as(&"hit_impact", &"light", 1.16 * sway, -3.5)
	if fallen:
		_play_as(&"hit_impact", &"death", 0.7 * sway, -1.0)
	if hurt:
		_play_as(&"hurt", &"hurt", sway)


## `calm` baja el volumen mientras se elige una carta.
func play_music(on: bool, calm: bool = false) -> void:
	_calm = calm
	apply_options()
	if on and not _music.playing:
		_music.play()
	_music.stream_paused = not on


func apply_options() -> void:
	var o: Progress.Options = Save.data.options
	_set_bus(&"Efectos", o.effects, o.muted)
	_set_bus(&"Musica", o.music, o.muted)
	_music.volume_db = Atlas.GAIN[&"music"] - (6.7 if _calm else 0.0)


func _set_bus(bus: StringName, volume: float, muted: bool) -> void:
	var i: int = AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(i, muted or volume <= 0.0)
