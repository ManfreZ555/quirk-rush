class_name ClauseData
extends Resource
## Media parte de un trato con Trueque: lo que te cuesta unas salas o lo que ganas después.

@export var id: StringName
@export var title: String
@export var icon: StringName
## Valor con trato Común, Raro y Épico. Con 0 no se ofrece en esa rareza.
@export var values: PackedInt32Array
## `{v}` se sustituye por el valor.
@export_multiline var text: String


func value(tier: int) -> int:
	return values[clampi(tier, 0, values.size() - 1)]


func describe(tier: int) -> String:
	return text.replace("{v}", str(value(tier)))


## La descripción en mitad de una frase, con la inicial en minúscula.
func clause(tier: int) -> String:
	var line: String = describe(tier)
	return line.left(1).to_lower() + line.substr(1)
