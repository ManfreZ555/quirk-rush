class_name VowData
extends Resource
## Una condición del Juramento de Héroe: hace la patrulla más difícil a cambio de más premio.

@export var id: StringName
@export var title: String
@export var icon: StringName
## Puntos de peligro que suma cada rango.
@export var costs: PackedInt32Array
## Valor de cada rango. En porcentaje, o en segundos si el texto lo dice.
@export var values: PackedInt32Array
## `{v}` se sustituye por el valor del rango.
@export_multiline var text: String


func max_rank() -> int:
	return costs.size()


## Valor del rango; 0 si la condición está apagada.
func value(rank: int) -> int:
	return values[rank - 1] if rank > 0 else 0


## Puntos que suman todos los rangos hasta el elegido.
func points(rank: int) -> int:
	var sum: int = 0
	for i: int in rank:
		sum += costs[i]
	return sum


## Apagada, enseña lo que haría el primer rango.
func describe(rank: int) -> String:
	return text.replace("{v}", str(value(maxi(1, rank))))
