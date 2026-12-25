class_name GhostView
extends CanvasGroup
## Estela de un solo color que deja un personaje al moverse deprisa.

const LIFE: float = 0.3

var _age: float = LIFE

@onready var _rig: Rig = %Rig


func is_free() -> bool:
	return _age >= LIFE


func copy(from: ActorView, color: Color, age: float = 0.0) -> void:
	_age = age
	from.copy_rig(_rig)
	position = from.position
	set_instance_shader_parameter(&"solid", Color(color, 1.0))
	visible = true


func advance(dt: float) -> void:
	if is_free():
		return
	_age += dt
	self_modulate.a = 0.6 * (1.0 - maxf(0.0, _age) / LIFE)
	visible = not is_free()
