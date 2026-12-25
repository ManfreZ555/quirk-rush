class_name BoonData
extends Resource
## Un don: lo da un mentor, o dos si es una sinergia.

@export var id: StringName
@export var title: String
@export var mentors: Array[StringName] = []
@export_enum("attack", "special", "dash", "shock", "passive", "duo") var slot: String = "attack"
## Valor con rareza Común. Cada rareza lo multiplica (ver Catalog.RARITY_POWER).
@export var base: float = 0.0
## El valor son segundos: se redondea a una décima.
@export var in_seconds: bool = false
## `{v}` se sustituye por el valor.
@export_multiline var text: String


func is_duo() -> bool:
	return slot == "duo"


func value(tier: int) -> float:
	if base == 0.0:
		return 1.0
	var v: float = base * Catalog.RARITY_POWER[tier]
	return roundf(v * 10.0) / 10.0 if in_seconds else roundf(v)


func value_text(tier: int) -> String:
	return ("%.1f" % value(tier)).trim_suffix(".0").replace(".", ",") if in_seconds else str(int(value(tier)))


func describe(tier: int) -> String:
	return text.replace("{v}", value_text(tier))
