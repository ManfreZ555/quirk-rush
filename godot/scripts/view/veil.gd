class_name Veil
extends Node2D
## Lo que cubre toda la arena: destellos, tiempo detenido, viñeta y cambio de sala.

enum Role { STASIS, PANEL, LOST, FLASH, CURTAIN }

const COLUMNS: int = 17

@export var role: Role = Role.FLASH

var tint := Color(0, 0, 0, 0)
var focus := Vector2.ZERO
var pattern: int = 0
var fade: float = 0.0
var leaving: bool = false


func refresh() -> void:
	queue_redraw()


func _draw() -> void:
	match role:
		Role.STASIS:
			if fade > 0.0:
				_stasis()
		Role.PANEL:
			if tint.a > 0.0:
				_fill(Palette.PAPER)
				FocusLines.draw(self, focus, Palette.INK, 84.0, pattern)
		Role.CURTAIN:
			if fade > 0.0:
				_curtain()
		_:
			if tint.a > 0.0:
				_fill(tint)


func _fill(color: Color) -> void:
	draw_rect(Rect2(-8, -8, 656, 376), color)


## Tiempo detenido: sepia y una esfera de reloj gigante que marca lo que queda.
func _stasis() -> void:
	var k: float = minf(1.0, fade * 3.0)
	var at := Vector2(320, 204)
	var sand := Color("ffe9b8", 0.55 * k)
	_fill(Color("c98a3c", 0.2 * k))
	Pix.ring(self, at, 150, sand, 3.0)
	for i: int in 12:
		var u := Vector2(cos(i * PI / 6.0), sin(i * PI / 6.0) * Geo.FLAT)
		Pix.line(self, at + u * 134.0, at + u * 144.0, 2.0 if i % 3 else 4.0, sand)
	var a: float = -PI / 2.0 + TAU * (1.0 - fade / 3.0)
	Pix.line(self, at, at + Vector2(cos(a), sin(a) * Geo.FLAT) * 122.0, 3.0, sand)


func _curtain() -> void:
	if fade < 0.03:   # el último resquicio no se ve: se ahorra dibujarlo
		return
	for i: int in COLUMNS:
		var w: float = roundf(40.0 * Pix.unit(fade * 1.7 - float(i if leaving else COLUMNS - 1 - i) / 24.0))
		if w <= 0.0:
			continue
		Pix.box(self, Color("08071e"), i * 40 - 1, 0, w + 2.0, 360)
		if w < 40.0:
			Pix.box(self, tint, i * 40 + w, 0, 3, 360)
			Pix.box(self, Color.WHITE, i * 40 + w + 3.0, 0, 1, 360)
