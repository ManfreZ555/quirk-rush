class_name Dice
extends RefCounted
## Azar de la partida. Las pruebas usan `seeded` para repetir la misma partida.

var _state: int = 0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()


static func seeded(value: int) -> Dice:
	var dice := Dice.new()
	dice._state = value
	return dice


## Número entre 0 (incluido) y 1 (excluido).
func roll() -> float:
	if _state == 0:
		return minf(_rng.randf(), 0.99999994)
	_state = _state * 16807 % 2147483647
	return _state / 2147483647.0


func below(chance: float) -> bool:
	return roll() < chance


func pick(list: Array) -> Variant:
	return list[int(roll() * list.size())]


func shuffled(list: Array) -> Array:
	var keyed: Array[Array] = []
	for i: int in list.size():
		keyed.append([roll(), i])
	keyed.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var out: Array = []
	for entry: Array in keyed:
		out.append(list[entry[1]])
	return out
