class_name MissionData
extends Resource
## Encargo que se cumple entre varias partidas.

@export var id: StringName
@export_multiline var text: String
## Contador de Sim.Stats que lo hace avanzar.
@export var stat: StringName
@export var goal: int
@export var cores: int
