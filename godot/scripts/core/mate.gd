class_name Mate
extends Actor
## Personaje que acompaña: el aliado que llamas o tu rival cuando te ayuda.

var t: float = 0.0
var mode: StringName
var plan: Array[Sim.Cue] = []


func _init(p_kind: StringName, p_id: StringName, p_pos: Vector2, p_facing: int, p_mode: StringName = &"") -> void:
	kind = p_kind
	id = p_id
	pos = p_pos
	facing = p_facing
	mode = p_mode
