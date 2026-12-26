class_name Screen
extends Control
## Base de las pantallas. Avisan con `chosen` y no saben quién las escucha.

signal chosen(action: StringName)

const MOVES: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right"]

## Quién recibe el foco al empezar a usar flechas o mando.
@export var first: Control


func open() -> void:
	visible = true


func close() -> void:
	visible = false


## Vuelve un paso dentro de la pantalla. Devuelve si había a dónde volver.
func step_back() -> bool:
	return false


## Marca ya la opción principal; se usa en los menús, no en las ofertas.
func focus_first() -> void:
	if first and first.is_visible_in_tree():
		first.grab_focus()


func link(button: BaseButton, action: StringName) -> void:
	button.pressed.connect(func() -> void: chosen.emit(action))


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or get_viewport().gui_get_focus_owner():
		return
	for move: StringName in MOVES:
		if event.is_action_pressed(move):
			focus_first()
			get_viewport().set_input_as_handled()
			return
