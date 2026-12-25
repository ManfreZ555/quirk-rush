class_name StyleData
extends Resource
## Forma de combatir. `hero` dice quién la usa.

@export var id: StringName
@export var title: String
@export var icon: StringName
@export var hero: StringName
@export_multiline var text: String
@export_multiline var lock_text: String
## Parte del daño que recibes con este estilo.
@export_range(0.5, 1.5, 0.01) var damage_taken: float = 1.0
