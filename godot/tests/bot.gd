class_name Bot
extends RefCounted
## Juega solo, sin gráficos. Sirve para medir la dificultad y encontrar atascos.

## Distancia a la que quiere estar y a la que ataca, por estilo y por técnica.
const WANT: Dictionary[StringName, float] = {&"punos": 40.0, &"canon": 170.0, &"prisma": 66.0, &"dispersion": 70.0, &"largo": 220.0, &"jabalina": 120.0}
const REACH: Dictionary[StringName, float] = {&"punos": 70.0, &"canon": 400.0, &"prisma": 104.0, &"dispersion": 125.0, &"jabalina": 180.0}

var skill: float
var _think: int = 0
var _input := Sim.Controls.new()


func _init(p_skill: float = 0.7) -> void:
	skill = p_skill


## Decide qué hacer en este fotograma. Si hay una oferta abierta, elige carta.
func drive(run: Run) -> Sim.Controls:
	_input.over = false
	_input.ally = false
	if run.phase == &"offer":
		_choose(run)
		return _input
	_think -= 1
	if _think > 0:
		return _input
	_think = 7
	_input = Sim.Controls.new()
	if run.stage == &"loot" and run.pickup:
		_go(run, run.pickup.pos)
	elif run.stage == &"doors":
		_go(run, run.doors[0].pos)
	else:
		_fight(run)
	return _input


func _choose(run: Run) -> void:
	var o: Sim.Offer = run.offer
	if o.kind != &"shop":
		run.choose(randi() % o.choices.size())
		return
	for i: int in o.choices.size():
		var skip: bool = o.choices[i].id == &"med" and run.hero.hp > run.hero.max_hp - 30
		if not skip and run.choose(i):
			return
	run.close_offer()


func _go(run: Run, to: Vector2) -> void:
	var a: float = Geo.angle(run.hero.pos, to)
	_input.move = Vector2(cos(a), sin(a) * Geo.FLAT)


func _fight(run: Run) -> void:
	var h: Hero = run.hero
	var foe: Foe = null
	for e: Foe in run.enemies:
		if not foe or Geo.dist(h.pos, e.pos) < Geo.dist(h.pos, foe.pos):
			foe = e
	var lost: Sim.Civil = null
	for c: Sim.Civil in run.civils:
		if c.state == &"trapped" and (not lost or Geo.dist(h.pos, c.pos) < Geo.dist(h.pos, lost.pos)):
			lost = c
	if foe:
		var d: float = Geo.dist(h.pos, foe.pos)
		var technique: StringName = run.arsenal.technique
		var want: float = WANT.get(technique, WANT[run.style])
		_input.fire = d < REACH.get(technique, REACH[run.style])
		if d > want:
			_go(run, foe.pos)
		elif d < want * 0.6 and run.style == &"canon":
			_go(run, Geo.point(h.pos, Geo.angle(foe.pos, h.pos), 60.0))
		_input.special = d < (130.0 if technique == &"embestida" else 250.0)
		_input.shock = d < 85.0 and run.enemies.size() > 1
		_input.ult = run.enemies.size() > 2 or foe.boss
		if not h.over and h.limit > 70.0 and d < 160.0 and randf() < 0.3:
			_input.over = true
		var alone: int = 0 if foe.kind == &"boss" or foe.kind == &"rival" else 1
		_input.ally = run.call_wait <= 0.0 and not run.helper and run.enemies.size() > alone
	if h.over and h.limit < 20.0 and randf() < skill:
		_input.over = true
	if lost and (not foe or Geo.dist(h.pos, lost.pos) < 160.0 or run.rescue_time < 25.0):
		_go(run, lost.pos)
	if _danger(run, h.pos) > 0 and randf() < skill:
		_escape(run)


func _escape(run: Run) -> void:
	var best: float = INF
	var dir: float = 0.0
	for i: int in 12:
		var a: float = i * PI / 6.0
		var p: Vector2 = Geo.clamp_arena(Geo.point(run.hero.pos, a, 70.0))
		var score: float = _danger(run, p) + randf() * 0.4 + Geo.dist(p, Geo.CENTER) / 900.0
		if score < best:
			best = score
			dir = a
	_input.move = Vector2(cos(dir), sin(dir) * Geo.FLAT)
	_input.dash = randf() < 0.75
	_input.fire = false


func _danger(run: Run, p: Vector2) -> int:
	var d: int = 0
	for t: Sim.Tell in run.tells:
		if t.kind == &"spawn" or t.progress < 0.35:
			continue
		if t.kind == &"line":
			if Geo.segment_dist(p, t.pos, t.to) < t.r + 14.0:
				d += 2
		elif Geo.dist(p, t.pos) < t.r + 6.0:
			d += 2
	for s: Sim.Shot in run.shots:
		if s.kind == &"enemy":
			for k: float in [0.08, 0.2, 0.32]:
				if Geo.dist(p, s.pos + s.vel * k) < 20.0:
					d += 1
	return d
