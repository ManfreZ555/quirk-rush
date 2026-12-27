class_name Effects
extends RefCounted
## Lista de efectos vivos. La comparten la capa del suelo y la de encima.

class Fx:
	var kind: StringName
	var pos: Vector2
	var to: Vector2
	var r: float = 0.0
	var life: float = 0.3
	var age: float = 0.0
	var wait: float = 0.0
	var color := Color.WHITE
	var width: float = 3.0
	var ramp := PackedColorArray()
	var dir: float = 0.0
	var half: float = 1.0
	var side: int = 1
	var heavy: bool = false
	var seed: float = 0.0
	var blast: StringName
	var flip: bool = false
	var z: float = 0.0

	## Avance de 0 a 1.
	func progress() -> float:
		return clampf((age - wait) / life, 0.0, 1.0)

const UNSEEN: Array[StringName] = [&"lamp", &"wave"]   ## No se dibujan: los usa la arena.
const ON_FLOOR: Array[StringName] = [&"ring", &"disc", &"suck"]

var list: Array[Fx] = []


func add(kind: StringName, life: float, pos: Vector2, r: float = 0.0, color := Color.WHITE) -> Fx:
	var f := Fx.new()
	f.kind = kind
	f.life = life
	f.pos = pos
	f.r = r
	f.color = color
	list.append(f)
	return f


func ring(pos: Vector2, r: float, color: Color, width: float, life: float = 0.4, wait: float = 0.0) -> void:
	var f: Fx = add(&"ring", life, pos, r, color)
	f.width = width
	f.wait = wait


## Varios anillos seguidos que se abren uno tras otro.
func rings(pos: Vector2, r: float, shrink: float, colors: PackedColorArray, count: int, width: float, thinner: float, life: float, delay: float) -> void:
	for i: int in count:
		ring(pos, r - i * shrink, colors[i], width - i * thinner, life, i * delay)


func star(pos: Vector2, r: float, ramp: PackedColorArray, spin: float, life: float) -> void:
	var f: Fx = add(&"star", life, pos, r)
	f.ramp = ramp
	f.dir = spin


func lamp(pos: Vector2, r: float, color: Color, life: float) -> void:
	add(&"lamp", life, pos, r, color)


## Onda de choque: dobla la imagen a su paso.
func wave(pos: Vector2, r: float, force: float, life: float) -> void:
	add(&"wave", life, pos, r).width = force


func advance(dt: float) -> void:
	var kept: Array[Fx] = []
	for f: Fx in list:
		f.age += dt
		if f.age < f.life + f.wait:
			kept.append(f)
	list = kept


func clear() -> void:
	list.clear()
