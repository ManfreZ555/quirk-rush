class_name CharmData
extends Resource
## Amuleto: eliges uno antes de salir a patrullar.

@export var id: StringName
@export var title: String
## Quién te lo dio.
@export var giver: String
@export var color: Color
@export var icon: StringName
## Mentor que te ofrece el primer don; vacío en los demás amuletos.
@export var mentor: StringName
## Fuerza del efecto, para los que tienen un número.
@export var value: int
## `{v}` se sustituye por el valor.
@export_multiline var text: String
@export_multiline var lock_text: String
## Seguidores que hacen falta para tenerlo.
@export var fans: int
## Hace falta haber ganado el Festival.
@export var needs_duel: bool = false


func describe() -> String:
	return text.replace("{v}", str(value))
