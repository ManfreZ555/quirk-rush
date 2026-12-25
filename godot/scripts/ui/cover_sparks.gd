class_name CoverSparks
extends Control
## Rayos alrededor del puño de la portada: cambian doce veces por segundo.

const COVER := Vector2(1672, 941)
const FIST := Vector2(1006, 832)

var _wait: float = 0.0


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.08
		queue_redraw()


func _draw() -> void:
	if randf() > 0.82:
		return
	var zoom: float = maxf(size.x / COVER.x, size.y / COVER.y)
	draw_set_transform((size - COVER * zoom) / 2.0, 0.0, Vector2(zoom, zoom))
	for i: int in randi_range(1, 3):
		var a: float = randf() * TAU
		var r: float = randf_range(70.0, 110.0)
		var b: float = a + randf_range(-0.8, 0.8)
		var reach: float = r + randf_range(40.0, 160.0)
		Pix.lightning(self, FIST + Vector2(cos(a), sin(a) * 0.75) * r, FIST + Vector2(cos(b), sin(b) * 0.8) * reach, Palette.ramp(&"mint"), 4.0, 15.0, 0.5)
