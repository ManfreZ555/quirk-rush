class_name Lights
extends Node2D
## Luces de la arena. Se apuntan en cada fotograma y se pintan dos veces: en
## blanco sobre un mapa pequeño (que abre huecos en la penumbra) y en color encima.

class Lamp:
	var pos: Vector2
	var r: float
	var color: Color
	var power: float

const MAP_SCALE: float = 0.25

@export var map_layer: Node2D
@export var hole: Texture2D
@export var glow: Texture2D

var _lamps: Array[Lamp] = []


func _ready() -> void:
	map_layer.draw.connect(_draw_map)


func add(pos: Vector2, r: float, color: Color, power: float = 1.0) -> void:
	var l := Lamp.new()
	l.pos = pos
	l.r = r
	l.color = color
	l.power = power
	_lamps.append(l)


func start_frame() -> void:
	_lamps.clear()


func finish_frame() -> void:
	queue_redraw()
	map_layer.queue_redraw()


func _draw() -> void:
	for l: Lamp in _lamps:
		if l.color.a > 0.0:
			var r: float = l.r * 0.85
			draw_texture_rect(glow, Rect2(l.pos.x - r, l.pos.y - r * 0.8, r * 2.0, r * 1.6), false, Color(l.color, 0.26 * l.power))


func _draw_map() -> void:
	for l: Lamp in _lamps:
		var r: float = l.r * MAP_SCALE
		var at: Vector2 = l.pos * MAP_SCALE
		map_layer.draw_texture_rect(hole, Rect2(at.x - r, at.y - r * 0.7, r * 2.0, r * 1.4), false, Color(1, 1, 1, minf(1.0, l.power)))
