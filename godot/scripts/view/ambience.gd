class_name Ambience
extends Node2D
## Vida del fondo de cada zona: drones de tráfico, banderines, lluvia, focos y gradas.

const SHIPS: int = 6

var zone: int = 0
var cheering: bool = false
var clock: float = 0.0


func _draw() -> void:
	for i: int in SHIPS:
		var dir: float = 1.0 if i % 2 else -1.0
		var x: float = fposmod(clock * (16.0 + i * 7.0) * dir + i * 131.0, 700.0) - 30.0
		var y: float = 12.0 + i * 8.0 + roundf(sin(clock * 0.7 + i))
		Pix.box(self, Color("1a1636"), x, y, 6, 2)
		Pix.box(self, Color("fff3b0"), x + 6.0 if dir > 0.0 else x - 1.0, y, 1, 1)
		if int(clock * 3.0 + i) % 2:
			Pix.box(self, Color("ff4a60"), x - 1.0 if dir > 0.0 else x + 6.0, y, 1, 1)
	match zone:
		0:
			for x: float in [34.0, 240.0, 392.0, 586.0]:
				_pennant(x, 36.0)
		1:
			for i: int in 34:
				var q: float = clock + i * 19.0
				Pix.box(self, Color("a9e2ff7a") if i % 3 else Color("e0c4ff88"), fmod(i * 47.0 + q * 46.0, 670.0) - 10.0, fmod(q * 330.0 + i * 61.0, 390.0) - 14.0, 1, 10)
		2:
			for beam: Vector2 in [Vector2(150, 0.5), Vector2(330, -0.36), Vector2(500, 0.43)]:
				var end: float = beam.x + sin(sin(clock * beam.y + beam.x) * 0.5) * 130.0
				Pix.poly(self, [Vector2(beam.x - 3, 72), Vector2(beam.x + 3, 72), Vector2(end + 22, -10), Vector2(end - 22, -10)], Color("ffd9c01a"))
		3: _stands()


func _pennant(x: float, y: float) -> void:
	Pix.box(self, Palette.INK, x - 1, y - 4, 3, 40)
	Pix.box(self, Color("929ad1"), x, y - 3, 1, 38)
	for i: int in 22:
		var wave: float = roundf(sin(clock * 4.0 - i * 0.42) * i * 0.11) + roundf(i * 0.17)
		var h: float = 17.0 - roundf(i * 0.34)
		Pix.box(self, Palette.INK, x + 2 + i, y + wave - 1.0, 1, h + 2.0)
		Pix.box(self, Color("19ffdc") if i % 7 < 2 else Color("00a9b0"), x + 2 + i, y + wave, 1, h)
	Pix.icon(self, &"star", Vector2(x + 11, y + 10 + roundf(sin(clock * 4.0 - 4.0) * 0.9)), 8, Palette.PAPER)


## Gradas del Festival: el público hace la ola y salta cuando hay algo que celebrar.
func _stands() -> void:
	for i: int in 16:
		var wave: float = pow(maxf(0.0, sin(clock * 2.2 - i * 0.42)), 6.0) * 6.0
		if cheering:
			wave += absf(sin(clock * 9.0 + i)) * 4.0
		var frame: int = int(clock * (9.0 if cheering else 3.2) + i * 0.5) % 2
		draw_texture_rect_region(Palette.crowd, Rect2(i * 40, -roundf(wave), 40, 70), Rect2(i * 40, frame * 76, 40, 70))
	Pix.box(self, Palette.INK, 0, 61, 640, 17)
	Pix.box(self, Color("2f2648"), 0, 63, 640, 13)
	Pix.box(self, Color("ffd034"), 0, 63, 640, 1)
	Pix.box(self, Color("d98a1c"), 0, 75, 640, 1)
	for i: int in 5:
		var x: float = roundf(fposmod(i * 160.0 - clock * 14.0, 800.0) - 80.0)
		var text: String = "ACADEMIA CÉNIT" if i % 2 else "FESTIVAL DE HÉROES"
		var w: float = Palette.title_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(Palette.title_font, Vector2(roundf(x - w / 2.0), 73), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("19ffdc") if i % 2 else Color("ffe27a"))
		Pix.icon(self, &"star", Vector2(x + 78, 70), 8, Color("ff8be0"))
	Pix.ring(self, Vector2(320, 190), 150, Color("ffd034", 0.3), 3.0)
	Pix.ring(self, Vector2(320, 190), 143, Color("fff3b0", 0.3), 1.0)
