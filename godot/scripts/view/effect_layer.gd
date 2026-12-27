class_name EffectLayer
extends Node2D
## Pinta los efectos: los del suelo o los que van por encima de los personajes.

const WIND: Array[Color] = [Color("fff6e2"), Color("bfe6ff"), Color("ffc7a3")]

@export var on_floor: bool = false

var effects: Effects
var hero_pos := Vector2.ZERO
var clock: float = 0.0


func _draw() -> void:
	if not effects:
		return
	for f: Effects.Fx in effects.list:
		if f.age < f.wait or Effects.UNSEEN.has(f.kind) or Effects.ON_FLOOR.has(f.kind) != on_floor:
			continue
		_paint(f, f.progress())


func _paint(f: Effects.Fx, k: float) -> void:
	match f.kind:
		&"ring":
			var width: float = f.width * (1.0 - k)
			if width > 0.4:
				Pix.ring(self, f.pos, f.r * Pix.ease_out(k), f.color, width)
		&"disc": Pix.oval(self, f.pos, f.r, Color(f.color, 0.7 * (1.0 - k)))
		&"suck":
			for i: int in 3:
				Pix.dashes(self, f.pos, f.r * maxf(0.0, 1.0 - k - i * 0.16), Color("c58bff") if i else Color("ecd4ff"), 9, -clock * 3.0 - i)
		&"slash": Pix.slash(self, hero_pos + Vector2(0, -13), f.dir, f.r, f.half, f.side, k, f.ramp, f.heavy)
		&"blast": _blast(f, k)
		&"star": _star(f, k)
		&"streak":
			var u := Vector2.from_angle(f.dir)
			Pix.line(self, f.pos + u * 40.0 * k, f.pos + u * (40.0 * k + f.r * (1.0 - k)), 1.0, f.color)
		&"zap":
			if k < 0.75:
				Pix.lightning(self, Vector2(f.pos.x + 14.0, -4.0), f.pos + Vector2(0, -2), f.ramp, 5.0 if k < 0.3 else 3.0, 10.0, 0.5)
				Pix.oval(self, f.pos, 13.0 * (1.0 - k), Palette.PAPER)
		&"chain": Pix.lightning(self, f.pos + Vector2(0, -14), f.to + Vector2(0, -14), Palette.ramp(&"centella"), 3.0 if k < 0.5 else 2.0, 7.0, 0.3)
		&"beam": _beam(f, k)
		&"pillar":
			var w: float = roundf(22.0 * (1.0 - k))
			Pix.box(self, Color(f.color, 0.4 * (1.0 - k)), f.pos.x - w, f.pos.y - 200.0, w * 2.0, 200)
			Pix.box(self, Color(1, 1, 1, 0.8 * (1.0 - k)), f.pos.x - w / 3.0, f.pos.y - 200.0, maxf(1.0, w / 1.5), 200)
		&"ult": _ultimate(f, k)
		&"focus": FocusLines.draw(self, f.pos, Color(f.color, 0.5 * (1.0 - k)), 250.0, int(f.age * 24.0) % 3)
		&"lance": _lance(f, k)
		&"spike": _spikes(f, k)
		&"gale": _gale(f, k)
		&"splat": _splat(f, k)


func _blast(f: Effects.Fx, k: float) -> void:
	var w: float = roundf(f.r * 2.3)
	var h: float = roundf(w * 84.0 / 96.0)
	var frame: int = mini(12, int(k * 13.0))
	var row: int = maxi(0, Atlas.BLASTS.find(f.blast)) * 2 + int(f.seed)
	var at := Vector2(f.pos.x - w / 2.0, f.pos.y - f.z - h * 0.56).round()
	draw_texture_rect_region(Palette.blasts, Rect2(at, Vector2(-w if f.flip else w, h)), Rect2(frame * 96, row * 84, 96, 84))


func _star(f: Effects.Fx, k: float) -> void:
	var s: float = f.r * (0.55 + k * 1.3 if k < 0.35 else 1.0)
	var fresh: bool = k < 0.5
	for i: int in 6:
		var a: float = f.dir + i * PI / 3.0 + (0.22 if i % 2 else 0.0)
		var length: float = s * (0.62 if i % 2 else 1.0)
		var u := Vector2(cos(a), sin(a) * 0.85)
		var from: Vector2 = f.pos + u * length * Pix.ease_in(k)
		Pix.line(self, from, f.pos + u * length, 4.0 if fresh else 3.0, f.ramp[2])
		Pix.line(self, from, f.pos + u * length, 2.0 if fresh else 1.0, f.ramp[0])
	if fresh:
		Pix.oval(self, f.pos, s * 0.42, f.ramp[1], 0.9)
		Pix.oval(self, f.pos, s * 0.28, f.ramp[0], 0.9)


func _beam(f: Effects.Fx, k: float) -> void:
	var ramp: PackedColorArray = Palette.ramp(&"red")
	var from: Vector2 = f.pos + Vector2(0, -13)
	var to: Vector2 = f.to + Vector2(0, -5)
	var widths: PackedFloat64Array = [2.2, 1.5, 1.0, 0.45]
	for i: int in 4:
		var w: float = roundf(f.r * widths[i] * (1.0 - k))
		if w >= 1.0:
			Pix.line(self, from, to, w, ramp[4 - i] if i < 3 else ramp[0])


func _ultimate(f: Effects.Fx, k: float) -> void:
	if k >= 0.7:
		return
	for i: int in 9:
		if (i + int(clock * 18.0)) % 3 == 0:
			continue
		var a: float = i * 0.7 + floorf(f.age * 14.0) * 0.35
		var reach: float = f.r * Pix.ease_out(minf(1.0, k * 2.2))
		Pix.lightning(self, hero_pos + Vector2(0, -24), f.pos + Vector2(cos(a), sin(a) * Geo.FLAT) * reach, Palette.ramp(&"gold"), 3.0, 12.0, 0.4)


func _lance(f: Effects.Fx, k: float) -> void:
	var out: float = Pix.unit((k - 0.45) / 0.55)
	var w: float = 8.0 * (1.0 - out)
	if w < 1.0:
		return
	var u := Vector2(cos(f.dir), sin(f.dir) * Geo.FLAT)
	var n := Vector2(-sin(f.dir), cos(f.dir) * Geo.FLAT + 0.35)
	var base: Vector2 = hero_pos + Vector2(0, -14) + Vector2(-sin(f.dir), cos(f.dir) * Geo.FLAT) * f.side * 5.0
	var from: float = 14.0 + out * f.r * 0.75
	var to: float = 14.0 + f.r * Pix.ease_out(Pix.unit(k * 3.0))
	var mid: Vector2 = base + u * (from + (to - from) * 0.28)
	var tail: Vector2 = base + u * from
	var tip: Vector2 = base + u * to
	Pix.poly(self, [tail - u, mid - n * (w + 2.0), tip + u * 5.0, mid + n * (w + 2.0)], Palette.INK)
	Pix.poly(self, [tail, mid - n * w, tip + u * 2.0, mid + n * w], f.ramp[3])
	Pix.poly(self, [tail, mid - n * w, tip + u, mid + n * w * 0.2], f.ramp[2])
	Pix.poly(self, [mid - n * w * 0.6, tip, mid - n * w * 0.1], f.ramp[0])


func _spikes(f: Effects.Fx, k: float) -> void:
	var up: float = Pix.ease_out(Pix.unit(k * 5.0)) * (1.0 - Pix.unit((k - 0.6) / 0.4))
	for i: int in (7 if f.r > 40.0 else 4):
		var a: float = i * 2.4 + f.seed
		var d: float = f.r * 0.55 if i else 0.0
		var h: float = (0.75 + fmod(i * 37.0 + f.seed * 13.0, 5.0) * 0.1 if i else 1.35) * f.r * up
		if h > 2.0:
			Pix.crystal(self, f.pos + Vector2(cos(a), sin(a) * Geo.FLAT) * d, maxf(2.0, f.r * (0.15 if i else 0.22)), h, cos(a) * d * 0.5 + (0.0 if i else 2.0), f.ramp)


func _gale(f: Effects.Fx, k: float) -> void:
	for i: int in 9:
		var off: float = (i / 8.0 - 0.5) * 1.15
		var reach: float = f.r * Pix.ease_out(Pix.unit(k * 1.5)) * (1.0 - absf(off) * 0.25)
		var tail: float = reach * minf(1.0, 0.35 + k * 0.6)
		var points := PackedVector2Array()
		for s: int in 9:
			var d: float = lerpf(tail, reach, s / 8.0)
			var a: float = f.dir + off + sin(d * 0.045 + i * 2.0 - clock * 14.0) * 0.05
			points.append(f.pos + Vector2(cos(a) * d, sin(a) * d * Geo.FLAT - 15.0))
		if reach - tail > 1.0:
			draw_polyline(points, Color(WIND[i % 3], 1.0 - k * k), 2.0 if i % 3 else 4.0)


func _splat(f: Effects.Fx, k: float) -> void:
	var fly: float = Pix.unit(k * 4.0)
	if fly < 1.0:
		var from: Vector2 = f.to + Vector2(0, -34)
		Pix.line(self, from.lerp(f.pos, fly * 0.6), from.lerp(f.pos, fly), 7.0, Color("14112a"))
	var grow: float = Pix.ease_out(Pix.unit(k * 2.2))
	var z: float = 1.0 - Pix.unit((k - 0.5) * 2.0)
	for i: int in 9:
		var a: float = f.seed + i * 0.698
		var reach: float = f.r * grow * (1.0 if i % 2 else 0.66)
		var color := Color("1c1a30") if i % 4 else Color("4c4968")
		Pix.poly(self, [
			f.pos + Vector2(cos(a - 0.24) * 9.0, -8.0 * z + sin(a - 0.24) * 6.0),
			f.pos + Vector2(cos(a) * reach, -22.0 * z * (i % 3) / 2.0 + sin(a) * reach * Geo.FLAT),
			f.pos + Vector2(cos(a + 0.24) * 9.0, -8.0 * z + sin(a + 0.24) * 6.0)], color)
