class_name Ambience
extends Node2D
## Vida del fondo de cada zona: tráfico, banderines, lluvia, tormenta, focos y gradas.

const SHIPS: int = 6
const SPARK_AT: Array[Vector2] = [Vector2(145, 63), Vector2(158, 69), Vector2(501, 52)]   ## Cables rotos de la cima.
const FIREWORKS: Array[Color] = [Color("ffd034"), Color("19ffdc"), Color("ff5fd2"), Color("f8f2e6")]

var zone: int = 0
var cheering: bool = false
var storm: float = 0.0      ## Rayo encendido, de 0 a 1.
var clock: float = 0.0


func _draw() -> void:
	match zone:
		0:
			_ships()
			_birds()
			for x: float in [34.0, 240.0, 392.0, 586.0]:
				_pennant(x, 36.0)
		1:
			_steam()
			_rain()
		2:
			_clouds()
			_searchlights()
			_sparks()
		3:
			_stands()
			_spotlights()


func _ships() -> void:
	for i: int in SHIPS:
		var dir: float = 1.0 if i % 2 else -1.0
		var x: float = fposmod(clock * (16.0 + i * 7.0) * dir + i * 131.0, 700.0) - 30.0
		var y: float = 12.0 + i * 8.0 + roundf(sin(clock * 0.7 + i))
		Pix.box(self, Color("1a1636"), x, y, 6, 2)
		Pix.box(self, Color("fff3b0"), x + 6.0 if dir > 0.0 else x - 1.0, y, 1, 1)
		if int(clock * 3.0 + i) % 2:
			Pix.box(self, Color("ff4a60"), x - 1.0 if dir > 0.0 else x + 6.0, y, 1, 1)


## Una bandada cruza el atardecer.
func _birds() -> void:
	var lead: float = fposmod(clock * 13.0, 900.0) - 120.0
	for i: int in 7:
		var side: float = 1.0 if i % 2 else -1.0
		var rank: float = ceilf(i / 2.0)
		var at := Vector2(roundf(lead - rank * 7.0), roundf(26.0 + side * rank * 3.0 + sin(clock * 1.3 + i) * 1.5))
		var up: bool = sin(clock * 9.0 + i * 1.7) > 0.0
		Pix.box(self, Color("3a1f4d"), at.x, at.y, 2, 1)
		Pix.box(self, Color("3a1f4d"), at.x - 2.0, at.y + (-1.0 if up else 1.0), 2, 1)
		Pix.box(self, Color("3a1f4d"), at.x + 2.0, at.y + (-1.0 if up else 1.0), 2, 1)


func _pennant(x: float, y: float) -> void:
	Pix.box(self, Palette.INK, x - 1, y - 4, 3, 40)
	Pix.box(self, Color("929ad1"), x, y - 3, 1, 38)
	for i: int in 22:
		var wave: float = roundf(sin(clock * 4.0 - i * 0.42) * i * 0.11) + roundf(i * 0.17)
		var h: float = 17.0 - roundf(i * 0.34)
		Pix.box(self, Palette.INK, x + 2 + i, y + wave - 1.0, 1, h + 2.0)
		Pix.box(self, Color("19ffdc") if i % 7 < 2 else Color("00a9b0"), x + 2 + i, y + wave, 1, h)
	Pix.icon(self, &"star", Vector2(x + 11, y + 10 + roundf(sin(clock * 4.0 - 4.0) * 0.9)), 8, Palette.PAPER)


# ---------- Distrito Neón ----------

## Lluvia en dos planos: la de lejos, fina y tenue; la de cerca, larga y rápida.
func _rain() -> void:
	for i: int in 54:
		var q: float = clock + i * 13.0
		Pix.box(self, Color("7f9cff40"), fmod(i * 61.0 + q * 28.0, 670.0) - 10.0, fmod(q * 230.0 + i * 47.0, 372.0) - 8.0, 1, 5)
	for i: int in 34:
		var q: float = clock + i * 19.0
		var at := Vector2(fmod(i * 47.0 + q * 46.0, 670.0) - 10.0, fmod(q * 330.0 + i * 61.0, 390.0) - 14.0)
		var tone: Color = Color("a9e2ff7a") if i % 3 else Color("e0c4ff88")
		Pix.box(self, tone, at.x, at.y, 1, 7)
		Pix.box(self, Color(tone, tone.a * 0.5), at.x - 1.0, at.y - 5.0, 1, 5)


## Vapor de las rejillas del bordillo.
func _steam() -> void:
	for x: float in [213.0, 312.0, 372.0]:
		for i: int in 5:
			var k: float = fposmod(clock * 0.32 + i * 0.2 + x * 0.013, 1.0)
			var at := Vector2(x + sin(k * 5.0 + i + x) * 5.0 * k, 80.0 - k * 34.0)
			Pix.oval(self, at, 3.0 + k * 8.0, Color("b9a8ff", 0.13 * sin(k * PI)), 0.8)


# ---------- Cima del Titán ----------

## Jirones de nube que pasan por delante de la torre.
func _clouds() -> void:
	var tone := Color("6a5fc4").lerp(Color("d9ccff"), storm)
	for i: int in 7:
		var x: float = fposmod(clock * (7.0 + i * 2.5) + i * 113.0, 820.0) - 90.0
		var y: float = 30.0 + (i * 17) % 42
		for j: int in 4:
			Pix.oval(self, Vector2(roundf(x + j * 17.0), roundf(y + sin(i + j * 1.9) * 3.0)), 15.0 - absf(j - 1.5) * 3.0, Color(tone, 0.07 + storm * 0.05), 0.34)


func _searchlights() -> void:
	for beam: Vector2 in [Vector2(150, 0.5), Vector2(330, -0.36), Vector2(500, 0.43)]:
		var end: float = beam.x + sin(sin(clock * beam.y + beam.x) * 0.5) * 130.0
		Pix.poly(self, [Vector2(beam.x - 3, 72), Vector2(beam.x + 3, 72), Vector2(end + 22, -10), Vector2(end - 22, -10)], Color("ffd9c01a"))


## Los cables rotos sueltan chispas a ratos.
func _sparks() -> void:
	for i: int in SPARK_AT.size():
		var turn: float = fposmod(clock * 0.55 + i * 0.37, 1.0)
		if turn > 0.32:
			continue
		for j: int in 7:
			var k: float = fposmod(turn * 7.0 + j * 0.14, 1.0)
			var way: float = sin(j * 2.4 + floorf(clock * 0.55) * 1.7) * 13.0
			Pix.box(self, Color("fff3c4") if k < 0.35 else Color("ff9a3c"), SPARK_AT[i].x + way * k, SPARK_AT[i].y + k * k * 24.0 - k * 6.0, 1, 1 if k > 0.6 else 2)


# ---------- Festival ----------

## Gradas del Festival: el público hace la ola y salta cuando hay algo que celebrar.
func _stands() -> void:
	for i: int in 16:
		var wave: float = pow(maxf(0.0, sin(clock * 2.2 - i * 0.42)), 6.0) * 6.0
		if cheering:
			wave += absf(sin(clock * 9.0 + i)) * 4.0
		var frame: int = int(clock * (9.0 if cheering else 3.2) + i * 0.5) % 2
		draw_texture_rect_region(Palette.crowd, Rect2(i * 40, -roundf(wave), 40, 70), Rect2(i * 40, frame * 76, 40, 70))
	Pix.box(self, Color("0b081870"), 0, 0, 640, 24)   # las filas de arriba quedan en penumbra
	Pix.box(self, Color("0b081840"), 0, 24, 640, 16)
	if cheering:
		_fireworks()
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


func _fireworks() -> void:
	for i: int in 5:
		var turn: float = clock * 0.9 + i * 0.21
		var k: float = fposmod(turn, 1.0)
		var seed_value: float = floorf(turn) * 7.3 + i * 31.7
		var at := Vector2(fposmod(seed_value * 97.0, 560.0) + 40.0, 12.0 + fposmod(seed_value * 13.0, 30.0))
		var tone: Color = FIREWORKS[int(seed_value) % 4]
		for j: int in 14:
			var a: float = j * TAU / 14.0
			var p: Vector2 = at + Vector2(cos(a), sin(a)) * Pix.ease_out(k) * (17.0 + (j % 2) * 9.0) + Vector2(0, k * k * 7.0)
			Pix.box(self, Color(tone.lerp(Color.WHITE, 0.5 if k < 0.3 else 0.0), 1.0 - k * k), p.x, p.y, 2 if k < 0.5 else 1, 2 if k < 0.5 else 1)


## Cuatro cañones de luz barren el escenario desde lo alto.
func _spotlights() -> void:
	for i: int in 4:
		var x: float = 80.0 + i * 160.0
		var end := Vector2(x + sin(clock * (0.5 + i * 0.13) + i * 1.9) * 120.0, 190.0 + cos(clock * 0.4 + i) * 40.0)
		var tone: Color = Color("ffd9a0") if i % 3 else Color("8ffff0")
		var strength: float = 0.085 if cheering else 0.05
		Pix.poly(self, [Vector2(x - 2, 0), Vector2(x + 2, 0), end + Vector2(34, 0), end - Vector2(34, 0)], Color(tone, strength))
		Pix.oval(self, end, 34, Color(tone, strength))
		Pix.oval(self, end, 24, Color(tone, strength * 0.9))
