class_name Dust
extends Node2D
## Partículas con física de píxel: chispas, humo, monedas, trozos de robot, confeti…

class Mote:
	var kind: StringName
	var pos: Vector2
	var z: float = 0.0
	var vel := Vector2.ZERO
	var vz: float = 0.0
	var gravity: float = 0.0
	var drag: float = 0.0
	var age: float = 0.0
	var life: float = 0.5
	var size: float = 2.0
	var color := Color.WHITE
	var ramp := PackedColorArray()
	var wait: float = 0.0
	var spin: float = 0.0
	var region: Rect2
	var tiny: bool = false

signal chunk_settled(mote: Mote)   ## Un trozo se queda en el suelo para siempre.

const SMOKE_TONES := "c9c7e6 77759a 3d3a5c"
const CONFETTI: Array[Color] = [Color("ffd034"), Color("19ffdc"), Color("ff5b74"), Color("c58bff"), Color("fffdf1")]

var limit: int = 420
var clock: float = 0.0
var _list: Array[Mote] = []


func add(kind: StringName, pos: Vector2, z: float, vel: Vector2, vz: float, life: float) -> Mote:
	var m := Mote.new()
	m.kind = kind
	m.pos = pos
	m.z = z
	m.vel = vel
	m.vz = vz
	m.life = life
	if _list.size() < limit:
		_list.append(m)
	elif kind != &"smoke":
		_list[randi() % _list.size()] = m
	return m


func clear() -> void:
	_list.clear()


## Chispas que saltan desde un punto. Con `dir` salen hacia un lado.
func burst(n: int, pos: Vector2, z: float, speed: float, colors: PackedColorArray, up: float = 60.0, dir: float = INF, spread: float = 1.2, life: float = 0.0) -> void:
	for i: int in n:
		var a: float = randf() * TAU if dir == INF else dir + randf_range(-0.5, 0.5) * spread
		var v: float = speed * randf_range(0.35, 1.1)
		var m: Mote = add(&"spark", pos, z, Vector2(cos(a), sin(a) * Geo.FLAT) * v, up * randf_range(0.3, 1.3), life if life > 0.0 else randf_range(0.22, 0.6))
		m.gravity = 330.0
		m.drag = 2.4
		m.color = colors[i % colors.size()]


func smoke(n: int, pos: Vector2, z: float, spread: float, tones: String = SMOKE_TONES, life: float = 0.0, rise: float = 0.0, size: float = 0.0) -> void:
	var ramp: PackedColorArray = Palette.hexes(tones)
	for i: int in n:
		var a: float = randf() * TAU
		var m: Mote = add(&"smoke", pos + Vector2(cos(a) * spread * 0.3, sin(a) * spread * 0.2), z, Vector2(cos(a) * spread * 1.6, sin(a) * spread * 0.8), rise if rise > 0.0 else randf_range(12.0, 34.0), life if life > 0.0 else randf_range(0.35, 0.75))
		m.drag = 3.6
		m.size = size if size > 0.0 else randf_range(3.0, 6.5)
		m.ramp = ramp


## Rompe el dibujo de un robot en trozos que rebotan y se quedan en el suelo.
func shatter(kind: StringName, column: int, facing: int, pos: Vector2, force: float, dir: float, cell: int = 7) -> void:
	var row: int = Atlas.FOES.find(kind)
	if row < 0:
		return
	var origin := Vector2(column * 128, row * 128)
	for at: Vector2 in ChunkMap.cells(row, cell):
		var side: float = (at.x - 64.0) * facing
		var a: float = atan2(at.y - 70.0, side)
		var push: float = force * randf_range(0.4, 1.2)
		var m: Mote = add(&"chunk", pos + Vector2(side, randf_range(-4.0, 4.0)), 104.0 - at.y, Vector2(cos(a) * push * 0.7 + cos(dir) * force * 0.8, randf_range(-0.25, 0.25) * push + sin(dir) * force * 0.35), randf_range(60.0, 210.0), randf_range(1.0, 1.7))
		m.region = Rect2(origin + at, Vector2(cell, cell))
		m.size = cell
		m.gravity = 520.0
		m.drag = 0.8
		m.spin = randf() * 4.0


## Monedas que saltan y luego vuelan hacia el héroe.
func coins(n: int, pos: Vector2) -> void:
	for i: int in n:
		var a: float = randf() * TAU
		var m: Mote = add(&"coin", pos, 14.0, Vector2(cos(a) * 70.0, sin(a) * 42.0), randf_range(90.0, 160.0), 2.2)
		m.gravity = 420.0
		m.drag = 2.0
		m.wait = 0.42 + i * 0.05


func confetti(n: int, pos: Vector2, spread: float = 40.0) -> void:
	for i: int in n:
		var a: float = randf() * TAU
		var m: Mote = add(&"confetti", pos + Vector2(randf_range(-0.5, 0.5) * spread, 0.0), randf_range(10.0, 30.0), Vector2(cos(a) * 90.0, sin(a) * 40.0), randf_range(90.0, 220.0), randf_range(1.4, 2.4))
		m.gravity = 150.0
		m.drag = 1.5
		m.color = CONFETTI[i % 5]


## Esquirlas de hielo, tinta, viento o cristal según la rampa.
func bits(n: int, pos: Vector2, z: float, speed: float, up: float, ramp: PackedColorArray, size: float = 3.0, gravity: float = 380.0, life: float = 0.5) -> void:
	for i: int in n:
		var a: float = randf() * TAU
		var v: float = speed * randf_range(0.4, 1.4)
		var m: Mote = add(&"bit", pos, z, Vector2(cos(a), sin(a) * Geo.FLAT) * v, up * randf_range(0.6, 1.6), life)
		m.gravity = gravity
		m.drag = 1.6
		m.size = size * randf_range(0.9, 1.5)
		m.ramp = ramp


func ember(pos: Vector2, z: float, rise: float, life: float, drift: float = 0.0, tiny: bool = false) -> void:
	add(&"ember", pos, z, Vector2(drift, 0.0), rise, life).tiny = tiny


func rising(pos: Vector2, z: float, rise: float, life: float, color: Color) -> void:
	add(&"spark", pos, z, Vector2.ZERO, rise, life).color = color


func advance(dt: float, time: float, hero: Vector2) -> void:
	clock = time
	var kept: Array[Mote] = []
	for m: Mote in _list:
		if _move(m, dt, hero):
			kept.append(m)
	_list = kept
	queue_redraw()


func _move(m: Mote, dt: float, hero: Vector2) -> bool:
	m.age += dt
	if m.age >= m.life:
		if m.kind == &"chunk" and m.z <= 1.0:
			chunk_settled.emit(m)
		return false
	m.vel *= exp(-m.drag * dt)
	m.vz -= m.gravity * dt
	m.pos += m.vel * dt
	m.z += m.vz * dt
	if m.z < 0.0:
		m.z = 0.0
		if m.kind == &"chunk" or m.kind == &"coin":
			m.vz = -m.vz * 0.42 if absf(m.vz) > 40.0 else 0.0
			m.vel *= 0.6
		elif m.gravity > 0.0:
			m.vz = -m.vz * 0.3
			m.vel.x *= 0.5
	if m.kind == &"coin" and m.age > m.wait:
		var d: Vector2 = hero - m.pos
		if d.length() < 9.0:
			return false
		m.vel = d.normalized() * (130.0 + (m.age - m.wait) * 620.0)
		m.z = maxf(m.z, 8.0)
		m.gravity = 0.0
		m.vz = 0.0
	return true


func _draw() -> void:
	for m: Mote in _list:
		_paint(m, m.age / m.life)


func _paint(m: Mote, k: float) -> void:
	var at := Vector2(roundf(m.pos.x), roundf(m.pos.y - m.z))
	match m.kind:
		&"spark":
			if k < 0.7 or int(clock * 40.0 + m.pos.x) % 2 == 0:
				Pix.line(self, at, at - Vector2(m.vel.x, m.vel.y - m.vz) * 0.028 + Vector2(0.5, 0.5), 2.0 if k < 0.45 else 1.0, m.color)
		&"smoke":
			var r: float = m.size * (0.6 + k * 1.6 if k < 0.3 else 1.1 - (k - 0.3) * 1.2)
			if r > 0.6:
				Pix.oval(self, at, r, m.ramp[mini(m.ramp.size() - 1, int(k * m.ramp.size()))], 0.9)
		&"chunk":
			if k < 0.82 or int(clock * 24.0) % 2 == 0:
				draw_chunk(self, m, 1.0)
		&"coin":
			var w: float = [4.0, 3.0, 1.0, 3.0][int(clock * 14.0 + m.wait * 9.0) % 4]
			Pix.box(self, Color("6e3a12"), at.x - w / 2.0 - 1.0, at.y - 3.0, w + 2.0, 6)
			Pix.box(self, Color("ffd034"), at.x - w / 2.0, at.y - 2.0, w, 4)
			if w > 1.0:
				Pix.box(self, Color("fff3b0"), at.x - w / 2.0, at.y - 2.0, 1, 3)
		&"ember":
			var s: float = (1.0 if int(m.life * 97.0) % 3 else 2.0) if m.tiny else 3.0 - floorf(k * 2.4)
			var sway: float = sin(clock * (2.0 if m.tiny else 7.0) + m.life * 40.0) * 3.0
			Pix.box(self, Color("fff0a3") if k < 0.4 else Color("ff9b3d") if k < 0.75 else Color("c9322f"), at.x + sway, at.y, s, s)
		&"confetti":
			Pix.box(self, m.color, at.x + sin(clock * 3.0 + m.life * 30.0) * 5.0, at.y, 2, 3.0 if sin(clock * 11.0 + m.life * 50.0) > 0.0 else 1.0)
		&"bit":
			var s: float = maxf(1.0, roundf(m.size * (1.0 - k)))
			Pix.box(self, m.ramp[4], at.x - s - 1.0, at.y - s, s * 2.0 + 2.0, s * 2.0)
			Pix.box(self, m.ramp[2], at.x - s, at.y - s, s * 2.0, s * 2.0)
			Pix.box(self, m.ramp[0], at.x - s, at.y - s, s, 1)


static func draw_chunk(c: CanvasItem, m: Mote, alpha: float) -> void:
	var turn: float = floorf(m.age * 9.0 + m.spin) * PI / 2.0 if m.z > 0.0 else 0.0
	c.draw_set_transform(Vector2(roundf(m.pos.x), roundf(m.pos.y - m.z - m.size / 2.0)), turn)
	c.draw_texture_rect_region(Palette.foes, Rect2(Vector2(-m.size, -m.size) / 2.0, Vector2(m.size, m.size)), m.region, Color(1, 1, 1, alpha))
	c.draw_set_transform(Vector2.ZERO)
