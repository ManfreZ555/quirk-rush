class_name AllyData
extends Resource
## Compañero de clase al que puedes llamar en combate.

@export var id: StringName
@export var title: String
@export var tag: String
@export var color: Color
@export var icon: StringName
## Seguidores necesarios para que acuda.
@export var fans: int
## Segundos que se queda en la arena.
@export var stay: float
@export_multiline var text: String
@export var lines: PackedStringArray
