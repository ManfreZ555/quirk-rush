class_name Gear
extends RefCounted
## Accesorios de los compañeros de clase: dan a cada uno su silueta.

const INK := Palette.INK


static func draw_back(c: CanvasItem, skin: StringName, p: BodyPose, a: Actor, t: float) -> void:
	match skin:
		&"cometa": _kite(c, p, a, t)
		&"farol": _lamp(c, p, a, t)
		&"tictac": _cog(c, p, a, t)
		&"tinta":
			if not a.pose:
				_brush(c, p, a, t)


static func draw_front(c: CanvasItem, skin: StringName, p: BodyPose, a: Actor, t: float) -> void:
	if skin == &"tinta" and a.pose:
		_brush(c, p, a, t)


static func _progress(a: Actor) -> float:
	return minf(1.0, a.pose.t / a.pose.dur) if a.pose else 0.0


## Cometa: una vela de rombo a la espalda que se hincha con cada ráfaga.
static func _kite(c: CanvasItem, p: BodyPose, a: Actor, t: float) -> void:
	var gust: float = sin(_progress(a) * PI)
	var f: float = sin(t * 7.0) * 1.6
	var m := Vector2(-9.0 + p.body.x, -46.0 + p.body.y - gust * 4.0)
	var w: float = 25.0 + f + gust * 5.0
	var top: Vector2 = m + Vector2(5.0, -19.0 - gust * 3.0)
	var left: Vector2 = m + Vector2(-w, 1.0 + f)
	var right: Vector2 = m + Vector2(w - 4.0, -1.0 - f)
	var low: Vector2 = m + Vector2(-4.0, 30.0)
	Pix.poly(c, [top + Vector2(0, -3), right + Vector2(4, 0), low + Vector2(0, 3), left + Vector2(-4, 0)], INK)
	Pix.poly(c, [top, m, left], Color("ffc7a3"))
	Pix.poly(c, [top, right, m], Color("ff8f6b"))
	Pix.poly(c, [left, m, low], Color("f0552f"))
	Pix.poly(c, [m, right, low], Color("c23a26"))
	Pix.line(c, top, low, 1.0, Color("5e3526"))
	Pix.line(c, left, right, 1.0, Color("5e3526"))
	var at: Vector2 = low + Vector2(0, 2)
	for i: int in 4:
		var next: Vector2 = at + Vector2(-7.0 - gust * 2.0, 3.0 + sin(t * 6.0 - i) * 3.0)
		Pix.line(c, at, next, 1.0, INK)
		Pix.box(c, INK, next.x - 3.0, next.y - 2.0, 7, 5)
		var cloth: Color = Color("6fb4e6") if i % 2 else Color("fff0d6")
		Pix.box(c, cloth, next.x - 2.0, next.y - 1.0, 2, 3)
		Pix.box(c, cloth, next.x + 1.0, next.y - 1.0, 2, 3)
		at = next


## Farol: un bastón de farola más alto que él, con la luz colgando.
static func _lamp(c: CanvasItem, p: BodyPose, a: Actor, t: float) -> void:
	var lift: float = sin(minf(1.0, _progress(a) * 2.0) * PI) * 9.0 if a.pose and a.pose.id == &"slam" else 0.0
	var x: float = roundf(p.far.x + 2.0)
	var foot := Vector2(x, 1.0 - lift)
	var top := Vector2(x, -63.0 - lift)
	var arm := Vector2(x + 12.0, top.y - 1.0)
	var l := Vector2(roundf(x + 12.0 + sin(t * 3.1) * 2.4), roundf(top.y + 9.0))
	Pix.line(c, foot, top, 5.0, INK)
	Pix.line(c, top, arm, 5.0, INK)
	Pix.line(c, foot, top, 3.0, Color("96631c"))
	Pix.line(c, foot + Vector2(-1, 0), top + Vector2(-1, 0), 1.0, Color("e8b04a"))
	Pix.line(c, top, arm, 3.0, Color("c9862a"))
	Pix.line(c, arm, l, 1.0, INK)
	Pix.box(c, Color("ffdd5947"), l.x - 11.0, l.y - 1.0, 23, 20)
	Pix.box(c, Color("ffdd5947"), l.x - 8.0, l.y - 4.0, 17, 26)
	Pix.box(c, INK, l.x - 7.0, l.y, 15, 18)
	Pix.box(c, Color("c9862a"), l.x - 6.0, l.y + 1.0, 13, 3)
	Pix.box(c, Color("fff0a3"), l.x - 5.0, l.y + 1.0, 6, 1)
	Pix.box(c, Color("ffc23d"), l.x - 5.0, l.y + 5.0, 11, 8)
	Pix.box(c, Color("fff7a9"), l.x - 3.0, l.y + 6.0, 7, 6)
	Pix.box(c, Color.WHITE, l.x - 1.0, l.y + 7.0 + roundf(sin(t * 11.0)), 3, 4)
	Pix.box(c, INK, l.x - 2.0, l.y + 5.0, 1, 8)
	Pix.box(c, INK, l.x + 3.0, l.y + 5.0, 1, 8)
	Pix.box(c, Color("96631c"), l.x - 6.0, l.y + 14.0, 13, 3)


## Tinta: un pincel de su tamaño que gotea.
static func _brush(c: CanvasItem, p: BodyPose, a: Actor, t: float) -> void:
	var dir: float = lerpf(-2.5, 0.75, Pix.ease_out(Pix.unit(_progress(a) * 1.9))) if a.pose else -2.12 + sin(t * 2.4) * 0.05
	var hand: Vector2 = p.near if a.pose else Vector2(-6, -16) + p.body
	var u := Vector2.from_angle(dir)
	var n: Vector2 = u.orthogonal()
	Pix.line(c, hand - u * 13.0, hand + u * 27.0, 5.0, INK)
	Pix.line(c, hand - u * 12.0, hand + u * 26.0, 3.0, Color("8a5236"))
	Pix.line(c, hand - u * 12.0 - Vector2(1, 0), hand + u * 24.0 - Vector2(1, 0), 1.0, Color("d0875a"))
	Pix.line(c, hand + u * 22.0, hand + u * 27.0, 5.0, Color("f0552f"))
	for tuft: Array in [[6.4, 50.0, INK], [4.6, 46.0, Color("f6ead0")]]:
		var w: float = tuft[0]
		var tip: float = tuft[1]
		var color: Color = tuft[2]
		Pix.poly(c, [hand + u * 27.0 + n * w, hand + u * 35.0 + n * w * 1.25, hand + u * tip, hand + u * 35.0 - n * w * 1.25, hand + u * 27.0 - n * w], color)
	Pix.poly(c, [hand + u * 36.0 + n * 4.6, hand + u * 47.0, hand + u * 36.0 - n * 4.6], Color("312e4a"))
	if not a.pose:
		var drip: Vector2 = hand + u * 46.0 + Vector2(0.0, fmod(t * 1.4, 1.0) * 22.0)
		Pix.box(c, INK, drip.x, drip.y, 2, 3)


## Tictac: un engranaje enorme a la espalda con su propia esfera.
static func _cog(c: CanvasItem, p: BodyPose, a: Actor, t: float) -> void:
	var at := Vector2(-8.0 + p.body.x, -31.0 + p.body.y)
	var spin: float = t * (7.0 if a.pose else 1.1)
	for ring: Array in [[7.0, INK, 25.0], [5.0, Color("c9862a"), 24.0]]:
		var w: float = ring[0]
		var color: Color = ring[1]
		var reach: float = ring[2]
		for i: int in 10:
			var u := Vector2.from_angle(spin + i * TAU / 10.0)
			Pix.line(c, at + u * 17.0, at + u * reach, w, color)
	for disc: Array in [[21.0, INK], [20.0, Color("c9862a")], [18.0, Color("e8b04a")], [15.0, INK], [14.0, Color("fff6e2")]]:
		var r: float = disc[0]
		var color: Color = disc[1]
		c.draw_circle(at.round(), r, color)
	for i: int in 12:
		var mark: Vector2 = at + Vector2.from_angle(i * TAU / 12.0) * 11.5
		var s: float = 1.0 if i % 3 else 2.0
		Pix.box(c, Color("6f1d3c"), mark.x, mark.y, s, s)
	Pix.line(c, at, at + Vector2.from_angle(spin) * 10.0, 2.0, Color("8a2747"))
	Pix.line(c, at, at + Vector2.from_angle(spin / 12.0) * 7.0, 2.0, INK)
