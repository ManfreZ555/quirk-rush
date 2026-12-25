class_name ModuleData
extends Resource
## Mejora del taller que cambia un ataque durante toda la partida.

@export var id: StringName
@export var title: String
@export var icon: StringName
## Vacío: sirve para todos los estilos.
@export var style: StringName
@export_multiline var text: String
## Texto distinto según el estilo de combate, si hace falta.
@export var text_by_style: Dictionary[StringName, String] = {}


func describe(for_style: StringName) -> String:
	return text_by_style.get(for_style, text)
