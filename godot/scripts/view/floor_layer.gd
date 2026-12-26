class_name FloorLayer
extends Node2D
## Lo que va pintado sobre el suelo: avisos de ataque, puertas, fuego y rescates.

var run: Run = null
var clock: float = 0.0


func _draw() -> void:
	if not run:
		return
	for c: Sim.Civil in run.civils:
		if c.state == &"trapped":
			_beacon(c)
	if run.halo:
		_halo(run.halo)
	for f: Sim.Fire in run.fires:
		var k: float = minf(1.0, f.t * 2.0)
		Pix.oval(self, f.pos, f.r, Color("7d1c2e", 0.53 * k))
		Pix.oval(self, f.pos, f.r * 0.72, Color("f0482f", 0.53 * k))
		Pix.oval(self, f.pos, f.r * 0.4, Color("ffb03a", 0.6 * k))
	for d: Sim.Door in run.doors:
		_door(d, Geo.dist(run.hero.pos, d.pos) < 60.0)
	for t: Sim.Tell in run.tells:
		_tell(t)


# ---------- avisos ----------

func _tell(t: Sim.Tell) -> void:
	var p: float = t.progress
	var last: bool = p > 0.8
	var blink: bool = last and int(clock * 22.0) % 2 == 1
	match t.kind:
		&"line": _tell_line(t, last, blink)
		&"spawn": _tell_spawn(t)
		_:
			var tone: Color = Color("ffb03a") if t.kind == &"bolt" else Palette.RED
			Pix.oval(self, t.pos, t.r, Color(tone, 0.2))
			Pix.oval(self, t.pos, t.r * p, Color("fff6dda0") if blink else Color(tone, 0.41))
			Pix.dashes(self, t.pos, t.r, Color("fff2b5") if last else tone, maxi(6, roundi(t.r / 5.0)), clock * 1.2, 2.0, 1.0 if last else 0.6)
			if t.kind == &"bolt":
				Pix.icon(self, &"bolt", t.pos + Vector2(0, -2), 16, Color.WHITE if blink else Color("ffdd59"))


func _tell_spawn(t: Sim.Tell) -> void:
	var p: float = t.progress
	Pix.oval(self, t.pos, t.r, Color(Palette.RED, 0.19))
	Pix.oval(self, t.pos, t.r * p, Color("ff8a5c40"))
	Pix.dashes(self, t.pos, t.r, Color("ff8a5c"), 6, clock * 0.9)
	Pix.dashes(self, t.pos, t.r * 0.6, Color("ffd9a0"), 4, -clock * 1.6, 1.0)
	for i: int in 7:
		var k: float = fmod(clock * 1.7 + i * 0.15, 1.0)
		Pix.box(self, Color("ffe5ab") if k < 0.5 else Color("ff8a5c"), t.pos.x + cos(i * 2.4) * t.r * 0.7, t.pos.y + sin(i * 2.4) * t.r * 0.4 - k * 34.0, 2, 4)
	var w: float = roundf(t.r * (0.2 + p * 0.5))
	Pix.box(self, Color("ff8a5c", 0.16 + p * 0.2), t.pos.x - w, t.pos.y - 74.0, w * 2.0, 74)


func _tell_line(t: Sim.Tell, last: bool, blink: bool) -> void:
	var a: float = Geo.angle(t.pos, t.to)
	var length: float = Geo.dist(t.pos, t.to)
	var u := Vector2(cos(a), sin(a) * Geo.FLAT)
	var n := Vector2(-sin(a), cos(a) * Geo.FLAT) * t.r
	var at: Vector2 = t.pos
	var full: Vector2 = u * length
	Pix.poly(self, [at - n, at + full - n, at + full + n, at + n], Color(Palette.RED, 0.23))
	var part: Vector2 = full * t.progress
	Pix.poly(self, [at - n, at + part - n, at + part + n, at + n], Color("fff6ddb0") if blink else Color(Palette.RED, 0.44))
	var arrow := Color("ff879566")
	var d: float = fmod(clock * 150.0, 34.0)
	while d < length:
		var s: Vector2 = n * 0.8
		var tip: Vector2 = at + u * (d + t.r * 0.8)
		Pix.poly(self, [at + u * d - s, at + u * (d + 5.0) - s, tip + u * 5.0, tip], arrow)
		Pix.poly(self, [tip, tip + u * 5.0, at + u * (d + 5.0) + s, at + u * d + s], arrow)
		d += 34.0
	var rim := Color("fff6dd") if last else Color("ff6f80")
	Pix.line(self, at - n, at + full - n, 1.0, rim)
	Pix.line(self, at + n, at + full + n, 1.0, rim)


# ---------- rescates y luz ----------

## Civil atrapado: un círculo que se llena mientras lo ayudas.
func _beacon(c: Sim.Civil) -> void:
	var green := Color("7dffb0")
	Pix.oval(self, c.pos, 31, Color(green, 0.25 if c.helped else 0.11))
	Pix.dashes(self, c.pos, 31, Palette.PAPER if c.helped else green, 10, clock * 0.5, 1.0, 0.6)
	if c.progress > 0.02:
		draw_set_transform(c.pos.round(), 0.0, Vector2(1.0, Geo.FLAT))
		draw_arc(Vector2.ZERO, 26.0, -PI / 2.0, -PI / 2.0 + TAU * c.progress, 40, green, 3.0)
		draw_set_transform(Vector2.ZERO)
	if not c.helped:
		var bob: float = roundf(absf(sin(clock * 5.0)) * 3.0)
		Pix.icon(self, &"civil", c.pos + Vector2(1, -40.0 - bob), 13, Palette.INK)
		Pix.icon(self, &"civil", c.pos + Vector2(0, -42.0 - bob), 12, green)


func _halo(q: Sim.Halo) -> void:
	var k: float = minf(1.0, q.t * 2.0)
	var r: float = q.r + sin(clock * 4.0) * 2.0
	Pix.oval(self, q.pos, r, Color("ffc23d", 0.2 * k))
	Pix.oval(self, q.pos, r * 0.6, Color("fff0a3", 0.2 * k))
	Pix.ring(self, q.pos, r, Color("ffc23d", k), 2.0)
	Pix.dashes(self, q.pos, r - 6.0, Color("fff7a9", k), 14, clock * 0.25, 2.0, 0.4)


# ---------- puertas ----------

func _door(d: Sim.Door, near: bool) -> void:
	var x: float = d.pos.x
	var color: Color = GameData.reward_color(d.reward)
	var k: float = Pix.unit(d.age / 0.45)
	var h: float = roundf(33.0 * k)
	var open: float = roundf(20.0 * Pix.ease_out(Pix.unit((d.age - 0.3) / 0.35)))
	for i: int in 4:
		Pix.poly(self, [Vector2(x - 20 + i * 2, 78), Vector2(x + 20 - i * 2, 78), Vector2(x + 38 - i * 5, 132 - i * 9), Vector2(x - 38 + i * 5, 132 - i * 9)], Color(color, 0.13 * k))
	Pix.box(self, Palette.INK, x - 27, 74 - h, 54, h + 6)
	Pix.box(self, Color("576099") if near else Color("333965"), x - 25, 76 - h, 50, h + 2)
	Pix.box(self, Color("929ad1"), x - 25, 76 - h, 50, 2)
	Pix.box(self, Color("0a0823"), x - 20, 81 - h, 40, h - 3.0)
	if h < 33.0:
		return
	Pix.box(self, Color(color, 0.42), x - 20, 48, 40, 30)
	for i: int in 7:
		var q: float = fmod(clock * (18.0 + i * 3.0) + i * 9.0, 28.0)
		Pix.box(self, Color(color, 0.8) if i % 3 else Color(1, 1, 1, 0.8), x - 18 + (i * 13) % 37, 76.0 - q, 1 + i % 2, 3)
	if open < 20.0:   # las hojas se esconden en el marco
		var leaf: float = 20.0 - open
		Pix.box(self, Color("333965"), x - 20, 48, leaf, 30)
		Pix.box(self, Color("e8a22a"), x - 23 + leaf, 48, 3, 30)
		Pix.box(self, Color("333965"), x + 20 - leaf, 48, leaf, 30)
		Pix.box(self, Color("e8a22a"), x + 20 - leaf, 48, 3, 30)
	for s: int in [-1, 1]:
		Pix.box(self, color if near or sin(clock * 6.0) > 0.0 else Color("333965"), x + s * 23 - 1, 51, 2, 5)
		if d.hard:
			Pix.icon(self, &"skull", Vector2(x + s * 35, 70), 12, Palette.INK)
			Pix.icon(self, &"skull", Vector2(x + s * 34, 69), 12, Color("ff5b74") if sin(clock * 7.0) > -0.4 else Color("ffb3b8"))
	if open < 16.0:
		return
	var at := Vector2(x, 62.0 + roundf(sin(clock * 3.0 + x) * 1.6))
	Pix.oval(self, at, 15.0 if near else 13.0, Palette.INK, 1.0)
	Pix.ring(self, at, 15.0 if near else 13.0, Color.WHITE if near else color, 2.0, 1.0)
	Pix.icon(self, GameData.reward_icon(d.reward), at, 16, color)
	Pix.label(self, GameData.reward_name(d.reward).to_upper(), Vector2(x, 94), Color.WHITE if near else color, 12)
	if d.hard:
		Pix.label(self, "ÉLITE · MEJOR BOTÍN", Vector2(x, 104), Color("ff8795"), 10)
	elif d.reward.type == &"deal":
		Pix.label(self, "PAGAS Y GANAS", Vector2(x, 104), Color("e4ffb0"), 10)
	elif d.rescue:
		Pix.label(self, "RESCATE", Vector2(x, 104), Color("7dffb0"), 10)
