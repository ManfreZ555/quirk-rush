class_name Scenery
extends RefCounted
## Lo que distingue a cada escenario: su fondo, su penumbra, sus luces fijas y
## cómo reacciona el suelo. Las posiciones siguen el dibujo de cada fondo.

class Bulb:
	var pos: Vector2
	var r: float
	var color: Color
	var beat: float   ## Ritmo del latido; 0, luz fija.

	func _init(x: float, y: float, p_r: float, tone: String, p_beat: float = 0.0) -> void:
		pos = Vector2(x, y)
		r = p_r
		color = Color(tone)
		beat = p_beat

var backdrop: Texture2D
var darkness: float
var ripple: float = 0.0            ## Vaivén de los reflejos del suelo.
var blink: float = 0.0
var pulse := Vector3.ZERO          ## Latido de las luces del fondo: fuerza, ritmo y desfase.
var mirror: float = 0.0            ## Opacidad del reflejo de los personajes.
var mirror_sway: float = 0.0
var floor_color := Color.BLACK
var bulbs: Array[Bulb] = []

static var _all: Array[Scenery] = []


static func of(zone: int) -> Scenery:
	if _all.is_empty():
		_all = [_rooftop(), _street(), _summit(), _stage()]
	return _all[zone]


## Azotea de la Academia al atardecer.
static func _rooftop() -> Scenery:
	var s := Scenery.new()
	s.backdrop = preload("res://assets/backgrounds/zone_0.webp")
	s.darkness = 0.2
	s.pulse = Vector3(0.12, 1.6, 0.02)
	for x: float in [197.0, 442.0]:
		s.bulbs.append(Bulb.new(x, 92, 74, "ff9a4a"))
	for x: float in [162.0, 322.0, 477.0]:
		s.bulbs.append(Bulb.new(x, 75, 30, "35e0ff"))
	for y: float in [142.0, 237.0]:
		s.bulbs.append(Bulb.new(8, y, 34, "35e0ff"))
		s.bulbs.append(Bulb.new(632, y, 34, "35e0ff"))
	for x: float in [36.0, 234.0, 383.0, 518.0, 609.0]:
		s.bulbs.append(Bulb.new(x, 46, 22, "ff3b4e", 2.6))
	return s


## Callejón del Distrito Neón bajo la lluvia.
static func _street() -> Scenery:
	var s := Scenery.new()
	s.backdrop = preload("res://assets/backgrounds/zone_1.webp")
	s.darkness = 0.2
	s.ripple = 1.7
	s.blink = 0.75
	s.pulse = Vector3(0.1, 2.1, 0.03)
	s.mirror = 0.4
	s.mirror_sway = 1.5
	s.floor_color = Color("2a2a5c")
	var signs: Array[Array] = [[57, 34, 40, "ff5fe0"], [103, 54, 62, "d05bff"], [208, 30, 58, "38b6ff"], [262, 46, 46, "ff6a3a"], [360, 46, 48, "ff5fe0"], [438, 46, 48, "ff5fe0"], [497, 54, 62, "3fe6ff"], [597, 46, 44, "ff5fe0"], [622, 330, 70, "ff4650"]]
	for row: Array in signs:
		s.bulbs.append(Bulb.new(row[0], row[1], row[2], row[3]))
	for spot: Vector2 in [Vector2(6, 45), Vector2(36, 45), Vector2(240, 45), Vector2(459, 45), Vector2(576, 41)]:
		s.bulbs.append(Bulb.new(spot.x, spot.y, 24, "ff5a3c", 1.3))
	for row: Array in [[103, 104, 40, "d05bff"], [206, 120, 34, "5f6cff"], [262, 112, 34, "ff5a3c"], [361, 116, 36, "e64bff"], [438, 112, 36, "e64bff"], [497, 112, 40, "35c8ff"]]:   # reflejos en el asfalto
		s.bulbs.append(Bulb.new(row[0], row[1], row[2], row[3]))
	return s


## Lo alto de la torre del Titán, por encima de las nubes.
static func _summit() -> Scenery:
	var s := Scenery.new()
	s.backdrop = preload("res://assets/backgrounds/zone_2.webp")
	s.darkness = 0.27
	s.pulse = Vector3(0.38, 3.2, 0.0)
	for spot: Vector2 in [Vector2(142, 77), Vector2(320, 77), Vector2(498, 77), Vector2(20, 165), Vector2(620, 165), Vector2(135, 304), Vector2(506, 304), Vector2(74, 330), Vector2(567, 330)]:
		s.bulbs.append(Bulb.new(spot.x, spot.y, 40, "ff2f3c", 3.2))
	for spot: Vector2 in [Vector2(28, 190), Vector2(24, 240), Vector2(100, 292), Vector2(612, 210), Vector2(540, 292), Vector2(560, 98)]:
		s.bulbs.append(Bulb.new(spot.x, spot.y, 38, "ff7a2f", 1.7))
	return s


## Escenario del Festival de Héroes.
static func _stage() -> Scenery:
	var s := Scenery.new()
	s.backdrop = preload("res://assets/backgrounds/zone_3.webp")
	s.darkness = 0.14
	s.pulse = Vector3(0.45, 6.0, -0.33)
	s.mirror = 0.2
	s.mirror_sway = 0.0
	s.floor_color = Color("3a2a58")
	for x: float in [176.0, 464.0]:
		s.bulbs.append(Bulb.new(x, 116, 110, "ffb35a"))
	for x: float in [120.0, 220.0, 320.0, 420.0, 520.0]:
		s.bulbs.append(Bulb.new(x, 78, 36, "ffc860"))
		s.bulbs.append(Bulb.new(x, 322, 36, "ffc860"))
	return s
