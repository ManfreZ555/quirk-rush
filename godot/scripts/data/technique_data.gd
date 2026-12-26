class_name TechniqueData
extends Resource
## Técnica: otra manera de pelear con un estilo. Se consigue y se mejora con núcleos.

@export var id: StringName
@export var title: String
@export var icon: StringName
@export var style: StringName
## Fuerza de cada rango.
@export var values: PackedInt32Array
## Núcleos que cuesta cada rango. El primero la desbloquea.
@export var costs: PackedInt32Array
## `{v}` se sustituye por el valor del rango.
@export_multiline var text: String


func max_rank() -> int:
	return values.size()


## Los rangos empiezan en 1; con 0 se lee como el primero, para enseñarla antes de tenerla.
func value(rank: int) -> int:
	return values[clampi(rank, 1, values.size()) - 1]


func describe(rank: int) -> String:
	return text.replace("{v}", str(value(rank)))
