class_name Actor
extends RefCounted
## Cualquier personaje de la arena. La escena lo lee para dibujarlo; las reglas lo modifican.

## Gesto en curso (golpe, lanzamiento, caída…).
class Pose:
	var id: StringName
	var t: float = 0.0
	var dur: float = 0.0
	var dir: float = 0.0

	func _init(p_id: StringName, p_dur: float, p_dir: float = 0.0) -> void:
		id = p_id
		dur = p_dur
		dir = p_dir

var kind: StringName
var id: StringName          ## Qué rival o aliado es; vacío en los demás.
var pos: Vector2
var radius: float = 9.0
var facing: int = 1
var moving: bool = false
var dashing: float = 0.0
var hp: int = 0
var max_hp: int = 0
var attack: float = 0.0
var hurt_time: float = 0.0
var pose: Pose = null
var jumped: bool = false    ## Acaba de aparecer en otro sitio: la escena no interpola.
var elite: bool = false
var boss: bool = false
var raged: bool = false
var burn_t: float = 0.0
var chill: float = 0.0
var frozen: float = 0.0
var inked: float = 0.0
var stun: float = 0.0


func act(p_id: StringName, dur: float, dir: float = 0.0) -> void:
	pose = Pose.new(p_id, dur, dir)


func advance_pose(dt: float) -> void:
	if pose:
		pose.t += dt
		if pose.t >= pose.dur:
			pose = null
