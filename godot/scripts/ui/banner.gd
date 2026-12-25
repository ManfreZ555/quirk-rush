class_name Banner
extends Control
## Rótulo de cine para jefes y zonas: las letras caen una a una.

const TITLE_SIZE: int = 72

var _title: String = ""
var _text: String = ""
var _tone := Color.WHITE
var _age: float = 0.0
var _life: float = 0.0


func announce(title: String, text: String, tone: Color, seconds: float) -> void:
	_title = title
	_text = text
	_tone = tone
	_age = 0.0
	_life = seconds
	visible = true


func hide_now() -> void:
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	if _age >= _life:
		visible = false
	queue_redraw()


func _draw() -> void:
	var open: float = Pix.ease_out(Pix.unit(_age / 0.2)) * Pix.unit((_life - _age) / 0.3)
	var half: float = 66.0 * open
	var mid: float = size.y / 2.0
	var dark := Color("0a0823f2")
	_strip(mid - half, half * 2.0, dark)
	_strip(mid - half - 3.0, 3.0, _tone)
	_strip(mid + half, 3.0, _tone)
	if open < 0.6:
		return
	var font: Font = Palette.title_font
	var gap: float = 6.0
	var width: float = -gap
	for letter: String in _title:
		width += font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE).x + gap
	var x: float = (size.x - width) / 2.0
	for i: int in _title.length():
		var k: float = Pix.unit((_age - 0.12 - i * 0.03) / 0.18)
		var letter: String = _title[i]
		if k > 0.0:
			var at := Vector2(x, mid + 14.0 - (1.0 - Pix.ease_out(k)) * 46.0)
			draw_string(font, at + Vector2(4, 5), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE, Color(Palette.INK, k))
			draw_string(font, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE, Color(_tone, k))
		x += font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE).x + gap
	draw_string(get_theme_default_font(), Vector2(0, mid + 46.0), _text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color("d5d4ec", Pix.unit((_age - 0.3) / 0.2)))


## Franja que se desvanece hacia los lados.
func _strip(y: float, h: float, color: Color) -> void:
	var clear := Color(color, 0.0)
	var a: float = size.x * 0.18
	draw_polygon([Vector2(0, y), Vector2(a, y), Vector2(a, y + h), Vector2(0, y + h)], [clear, color, color, clear])
	draw_rect(Rect2(a, y, size.x - a * 2.0, h), color)
	draw_polygon([Vector2(size.x - a, y), Vector2(size.x, y), Vector2(size.x, y + h), Vector2(size.x - a, y + h)], [color, clear, clear, color])
