class_name ShotLayer
extends Node2D
## Proyectiles, sombras de los personajes y estrellas de aturdimiento.

var run: Run = null
var clock: float = 0.0
var attack_ramp := PackedColorArray()
var special_ramp := PackedColorArray()


func _draw() -> void:
	if not run:
		return
	for s: Sim.Shot in run.shots:
		_shot(s, special_ramp if s.kind == &"special" else attack_ramp)
	for e: Foe in run.enemies:
		if e.stun > 0.0 and e.frozen <= 0.0:
			for i: int in 3:
				var a: float = clock * 6.0 + i * 2.1
				Pix.box(self, Color("fff7a9") if i % 2 else Color("ffdd59"), e.pos.x + cos(a) * 12.0, e.pos.y - GameData.catalog.foe(e.kind).height + 4.0 + sin(a) * 4.0, 3, 3)


func _shot(s: Sim.Shot, ramp: PackedColorArray) -> void:
	var at: Vector2 = s.pos + Vector2(0, -13)
	var u: Vector2 = s.vel.normalized()
	if s.kind == &"special" or s.kind == &"wave":
		var reach: float = (20.0 if s.kind == &"wave" else 32.0) + int(clock * 24.0) % 2
		for i: int in range(2, -1, -1):
			Pix.slash(self, at - u * (12.0 + i * 7.0), atan2(u.y / Geo.FLAT, u.x), reach - i * 4.0, 1.35, -1 if i % 2 else 1, 0.16 + i * 0.16, ramp, true)
		return
	if s.kind == &"shard":   # lanza de cristal arrojada, con la estela por detrás
		var n: Vector2 = u.orthogonal() * s.r * 0.42
		for i: int in range(3, 0, -1):
			Pix.line(self, at - u * (10.0 + i * 9.0), at - u * (4.0 + i * 9.0), 4.0 - i, ramp[4 - i])
		Pix.poly(self, [at - u * 19.0, at - n * 1.5, at + u * 17.0, at + n * 1.5], Palette.INK)
		Pix.poly(self, [at - u * 16.0, at - n, at + u * 14.0, at + n], ramp[2])
		Pix.poly(self, [at - u * 10.0, at - n * 0.7, at + u * 12.0], ramp[0])
		return
	var q: PackedColorArray = Palette.ramp(&"red") if s.kind == &"enemy" else ramp
	for i: int in range(5, 0, -1):
		var w: float = maxf(1.0, roundf((1.0 - i / 6.0) * s.r))
		var p: Vector2 = at - u * i * s.r * 0.85
		Pix.box(self, q[4 if i > 3 else 3 if i > 1 else 2], p.x - w / 2.0, p.y - w / 2.0, w, w)
	Pix.oval(self, at, s.r + 1.0, q[4], 1.0)
	Pix.oval(self, at, s.r, q[2], 1.0)
	Pix.oval(self, at - Vector2.ONE, s.r * 0.55, q[int(clock * 20.0) % 2], 1.0)
