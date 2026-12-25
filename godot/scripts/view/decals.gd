class_name Decals
extends Node2D
## Marcas que se quedan en el suelo toda la sala. Pinta una vez sobre una textura
## que no se borra, así que no cuesta nada tener muchas.

@export var target: SubViewport

var _pending: Array[Callable] = []


func clear() -> void:
	_pending.clear()
	target.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	_request()


func scorch(at: Vector2, r: float) -> void:
	_queue(func() -> void:
		var ink := Color("0d0a20")
		Pix.oval(self, at, r, Color(ink, 0.3))
		Pix.oval(self, at, r * 0.6, Color(ink, 0.34))
		for i: int in 9:
			var a: float = randf() * TAU
			var q: float = r * randf_range(0.9, 1.4)
			Pix.box(self, Color(ink, 0.5), at.x + cos(a) * q, at.y + sin(a) * q * Geo.FLAT, randf_range(2.0, 5.0), 2))


func crack(at: Vector2, r: float) -> void:
	_queue(func() -> void:
		for i: int in 7:
			var a: float = i * 0.9 + randf() * 0.5
			var p: Vector2 = at
			for s: int in 4:
				var next: Vector2 = p + Vector2(cos(a), sin(a) * Geo.FLAT) * r * randf_range(0.14, 0.3)
				Pix.line(self, p, next, 2.0 if s < 2 else 1.0, Color("100d26", 0.55))
				p = next
				a += randf_range(-0.55, 0.55))


## Mancha de tinta.
func blot(at: Vector2, r: float) -> void:
	_queue(func() -> void:
		Pix.oval(self, at, r * 0.62, Color("14112a", 0.62))
		for i: int in 11:
			var a: float = i * 0.571 + randf() * 0.4
			var q: float = r * randf_range(0.55, 1.05)
			Pix.oval(self, at + Vector2(cos(a), sin(a) * Geo.FLAT) * q, randf_range(2.0, 8.0), Color("14112a", 0.62)))


func chunk(m: Dust.Mote) -> void:
	_queue(func() -> void: Dust.draw_chunk(self, m, 0.55))


func _queue(paint: Callable) -> void:
	_pending.append(paint)
	_request()


func _request() -> void:
	queue_redraw()
	target.render_target_update_mode = SubViewport.UPDATE_ONCE


func _draw() -> void:
	for paint: Callable in _pending:
		paint.call()
	_pending.clear()
