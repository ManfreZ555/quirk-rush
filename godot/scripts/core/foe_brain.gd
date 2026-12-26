class_name FoeBrain
extends RefCounted
## Qué hace cada rival: moverse, avisar y atacar.


static func think(run: Run, e: Foe, dt: float) -> void:
	_timers(run, e, dt)
	if e.burn_t > 0.0:
		e.burn_t -= dt
		e.burn_tick -= dt
		if e.burn_tick <= 0.0:
			e.burn_tick += 0.5
			run.hit(e, e.burn_dps * 0.5, &"burn")
			if e.hp <= 0:
				return
	e.chill = maxf(0.0, e.chill - dt)
	e.inked = maxf(0.0, e.inked - dt)
	e.stun = maxf(0.0, e.stun - dt)
	if e.knockback > 2.0:
		_fly_back(run, e, dt)
		if e.hp <= 0:
			return
	if e.frozen > 0.0:
		e.frozen -= dt
		return
	if e.stun > 0.0:
		return
	dt *= run.pace(e)
	e.wait -= dt
	e.evade -= dt
	if e.slip > 0.0:
		e.slip -= dt
		e.moving = true
		e.pos = Geo.clamp_arena(Geo.point(e.pos, e.direction, dt * 560.0))
		run.collide(e)
		return
	if e.kind == &"escudo" and e.open <= 0.0 and not run.is_aiming(e):
		var a: float = Geo.turn(e.look, Geo.angle(e.pos, run.hero.pos))
		e.look += signf(a) * minf(absf(a), dt * 2.1)
	if e.rush > 0.0:
		e.moving = true
		e.pos = Geo.point(e.pos, e.direction, minf(dt, e.rush) * 710.0)
		e.rush -= dt
		e.pos = Geo.clamp_arena(e.pos)
		if Geo.dist(e.pos, run.hero.pos) < 25.0:
			run.hurt(e.rush_damage)
		return
	if e.wait > 0.0:
		_reposition(run, e, dt)
		return
	e.facing = -1 if run.hero.pos.x < e.pos.x else 1
	match e.kind:
		&"boss": _boss(run, e)
		&"rival": _rival(run, e)
		&"sombra": _sombra(run, e)
		_: _robot(run, e, dt)


static func _timers(run: Run, e: Foe, dt: float) -> void:
	e.advance_pose(dt)
	e.hurt_time = maxf(0.0, e.hurt_time - dt)
	e.dashing = 0.1 if e.rush > 0.0 or e.slip > 0.0 else 0.0
	e.open = maxf(0.0, e.open - dt)
	e.steam = maxf(0.0, e.steam - dt)
	if e.kind == &"escudo" and e.guard <= 0.0 and e.open <= 0.0:
		e.guard = GameData.GUARD
		run.event(&"guardup", e.pos)
	e.attack = maxf(0.0, e.attack - dt / 0.24)
	e.moving = false


static func _fly_back(run: Run, e: Foe, dt: float) -> void:
	var free: Vector2 = Geo.point(e.pos, e.direction, e.knockback * dt)
	e.pos = Geo.clamp_arena(free)
	var wall: bool = e.pos.distance_to(free) > 0.05
	if not wall:
		wall = run.collide(e)
	if wall and e.knockback > 110.0:
		run.slam_into(e)
		if e.hp <= 0:
			return
	e.knockback *= exp(-dt * 9.0)


## Entre ataque y ataque rodean al héroe o guardan las distancias.
static func _reposition(run: Run, e: Foe, dt: float) -> void:
	var h: Hero = run.hero
	var d: float = Geo.dist(e.pos, h.pos)
	if (e.kind == &"sombra" or e.kind == &"rival") and e.knockback <= 2.0 and e.attack <= 0.0 and not run.is_aiming(e):
		var want: float = 105.0 if e.kind == &"rival" else 130.0
		var side: float = -1.0 if e.pattern % 2 else 1.0
		var off: float = clampf((d - want) / 50.0, -1.0, 1.0)
		_walk(run, e, Geo.angle(e.pos, h.pos) + side * (PI / 2.0 - off * 1.2), dt * e.speed * (1.25 if e.raged else 1.0))
	elif (e.kind == &"gunner" or e.kind == &"laser") and e.wait < 1.0 and e.knockback <= 2.0 and not run.is_aiming(e):
		var away: bool = d < (170.0 if e.kind == &"laser" else 135.0)
		var turn: float = PI if away else (-1.0 if e.pattern % 2 else 1.0) * PI / 2.0
		_walk(run, e, Geo.angle(e.pos, h.pos) + turn, dt * e.speed)


static func _walk(run: Run, e: Foe, dir: float, distance: float) -> void:
	e.moving = true
	e.facing = -1 if run.hero.pos.x < e.pos.x else 1
	e.pos = Geo.clamp_arena(Geo.point(e.pos, dir, distance))
	run.collide(e)


## Se deshace en humo y reaparece a tu espalda.
static func _sombra(run: Run, e: Foe) -> void:
	var h: Hero = run.hero
	e.pattern += 1
	run.event(&"blink", e.pos, e.radius)
	e.pos = Geo.clamp_arena(Geo.point(h.pos, Geo.angle(e.pos, h.pos), 34.0))
	run.collide(e)
	e.facing = -1 if h.pos.x < e.pos.x else 1
	e.jumped = true
	run.event(&"blink", e.pos, e.radius)
	var a: float = Geo.angle(e.pos, h.pos)
	e.act(&"wind", 0.55, a)
	run.strike(e, Geo.point(e.pos, a, 20.0), 48.0 if e.elite else 38.0, 0.55, 11, 0, func() -> void: e.act(&"cross", 0.3, a))
	e.wait = 2.1


static func _robot(run: Run, e: Foe, dt: float) -> void:
	var h: Hero = run.hero
	var d: float = Geo.dist(e.pos, h.pos)
	if e.kind == &"escudo" and d < 92.0:   # embestida: mientras carga baja la guardia
		_charge(run, e)
		return
	var dir: float = Geo.angle(e.pos, h.pos)
	match e.kind:
		&"gunner":
			if d < 260.0:
				e.pattern += 1
				run.volley(e, 3 if (run.room > 3 and e.pattern % 2 == 0) or e.elite else 1, 0.26, 170.0 + 6.0 * run.room)
				return
		&"laser":
			if d < 420.0:
				_snipe(run, e, dir)
				return
		&"bomb":
			if d < 42.0:
				e.wait = 9.0
				run.warn(&"strike", e, e.pos, 50.0, 0.62, func() -> void: _detonate(run, e), e.pos)
				return
		_:
			var brute: bool = e.kind == &"brute"
			if d < (62.0 if brute else 44.0):
				var at: Vector2 = Geo.point(e.pos, dir, minf(d, 30.0 if brute else 22.0))
				run.strike(e, at, 69.0 if brute else 36.0, 0.8 if brute else 0.51, 18 if brute else 9, 8 if brute and e.elite else 0)
				e.wait = 1.64 if brute else 1.18
				return
	e.pos = Geo.point(e.pos, dir, e.speed * dt)
	e.moving = true
	for o: Foe in run.enemies:
		if o == e or o.hp <= 0:
			continue
		var gap: float = e.radius + o.radius + 4.0 - Geo.dist(e.pos, o.pos)
		if gap > 0.0:
			e.pos = Geo.point(e.pos, Geo.angle(o.pos, e.pos), gap * minf(1.0, dt * 11.0))
	e.pos = Geo.clamp_arena(e.pos)
	run.collide(e)


static func _charge(run: Run, e: Foe) -> void:
	var a: float = e.look
	var to: Vector2 = Geo.clamp_arena(Geo.point(e.pos, a, 104.0))
	e.act(&"wind", 0.62, a)
	run.warn(&"line", e, e.pos, 17.0, 0.62, func() -> void:
		e.direction = a
		e.rush = 0.14
		e.rush_damage = 15
		e.open = 1.0
		e.attack = 1.0
		e.act(&"lunge", 0.34, a)
		run.event(&"shoot", e.pos, 25.0, 0, to), to)
	e.wait = 2.0


static func _snipe(run: Run, e: Foe, dir: float) -> void:
	e.pattern += 1
	e.wait = 2.5
	for i: int in (2 if e.elite else 1):
		var a: float = dir + ((0.35 if e.pattern % 2 else -0.35) if i else 0.0)
		var to: Vector2 = run.ray(e.pos, a)
		run.warn(&"line", e, e.pos, 7.0, 1.0 + i * 0.22, func() -> void:
			e.attack = 1.0
			run.event(&"beam", e.pos, 7.0, 0, to)
			if Geo.segment_dist(run.hero.pos, e.pos, to) < 14.0:
				run.hurt(15), to)


static func _detonate(run: Run, e: Foe) -> void:
	run.event(&"boom", e.pos, 54.0)
	if Geo.dist(run.hero.pos, e.pos) < 50.0:
		run.hurt(17)
	var at: Vector2 = e.pos
	e.armor = 0
	var left: int = e.hp
	e.hp = 0
	if left > 0:
		run.defeat(e)
	for o: Foe in run.blast(at, 54.0, 40.0, &"blast"):
		run.shove(o, Geo.angle(at, o.pos), 240.0, true)


# ---------- tu rival de la academia ----------

static func _rival(run: Run, e: Foe) -> void:
	var h: Hero = run.hero
	var d: float = Geo.dist(e.pos, h.pos)
	var dir: float = Geo.angle(e.pos, h.pos)
	var t: float = 0.44 if e.raged else 0.56
	if e.hp < e.max_hp * run.rage_at and not e.raged:
		e.raged = true
		e.pattern = 0
		e.max_armor = roundi(e.max_hp * 0.14)
		e.armor = e.max_armor
		e.wait = 1.1
		run.freeze = 0.1
		e.act(&"power", 0.8)
		var ev: Sim.Event = run.event(&"rage", e.pos, 110.0)
		ev.src = &"duel"
		ev.who = e
		run.bubble(e, GameData.catalog.hero(e.id).rage_line)
		return
	var cycle: Array[StringName] = [&"lunge", &"spikes", &"fan", &"lunge", &"ring"]
	if e.raged:
		cycle = [&"lunge", &"cross", &"fan", &"lunge", &"ring", &"rain"]
	var move: StringName = cycle[e.pattern % cycle.size()]
	e.pattern += 1
	if d < 62.0 and run.dice.below(0.35):
		move = &"ring"
	match move:
		&"lunge":
			var to: Vector2 = Geo.clamp_arena(Geo.point(e.pos, dir, minf(d + 60.0, 260.0)))
			var time: float = Geo.dist(e.pos, to) / 710.0
			e.act(&"wind", t, dir)
			run.warn(&"line", e, e.pos, 13.0, t, func() -> void:
				e.direction = Geo.angle(e.pos, to)
				e.rush = time
				e.rush_damage = 14
				e.attack = 1.0
				e.act(&"lunge", 0.34, e.direction)
				run.event(&"shoot", e.pos, 25.0, 0, to), to)
			e.wait = t + time + (0.5 if e.raged else 0.75)
		&"spikes":
			e.act(&"cast", 0.6, dir)
			_spikes(run, e, dir, t)
			e.wait = t + 1.2
		&"cross":
			e.act(&"slam", 0.6)
			for a: float in [-0.42, 0.0, 0.42]:
				_spikes(run, e, dir + a, t)
			e.wait = t + 1.3
		&"fan":
			e.act(&"wind", t, dir)
			run.volley(e, 7 if e.raged else 5, 0.19, 205.0)
			e.wait = t + 1.0
		&"ring":
			e.act(&"wind", t, dir)
			run.strike(e, e.pos, 72.0, t, 14, 14 if e.raged else 9, func() -> void: e.act(&"slam", 0.4))
			e.wait = t + 1.0
		&"rain":
			e.act(&"ult", 0.8)
			for i: int in 7:
				var at: Vector2 = _rain_spot(run, i)
				run.warn(&"strike", e, at, 34.0, 0.75 + i * 0.12, func() -> void: _sting(run, e, at, 34.0), at)
			e.wait = 2.1


static func _rain_spot(run: Run, i: int) -> Vector2:
	if i == 0:
		return Geo.clamp_arena(run.hero.pos)
	var x: float = 60.0 + run.dice.roll() * 520.0
	return Geo.clamp_arena(Vector2(x, 96.0 + run.dice.roll() * 204.0))


## Hilera de púas (o rayos, si el rival es Rush) que avanza por el suelo.
static func _spikes(run: Run, e: Foe, dir: float, t: float) -> void:
	for i: int in 8:
		var at: Vector2 = Geo.point(e.pos, dir, 34.0 + i * 34.0)
		if at.x < 30.0 or at.x > 610.0 or at.y < 88.0 or at.y > 312.0:
			break
		run.warn(&"strike", e, at, 24.0, t + i * 0.085, func() -> void: _sting(run, e, at, 24.0), at)


static func _sting(run: Run, e: Foe, at: Vector2, r: float) -> void:
	run.event(&"spike" if e.id == &"prisma" else &"zap", at, r).foe_side = true
	if Geo.dist(run.hero.pos, at) < r:
		run.hurt(12)


## En la segunda fase del Titán, tu rival aparece para echarte una mano.
static func rival_help(run: Run, titan: Foe) -> void:
	if run.helped:
		return
	run.helped = true
	run.after(1.5, func() -> void:
		if titan.hp <= 0:
			return
		var left: bool = run.hero.pos.x > 320.0
		var g := Mate.new(&"rival", run.rival_id, Vector2(70.0 if left else 570.0, 214.0), 1 if left else -1, &"assist")
		run.guest = g
		run.event(&"assist", g.pos, 60.0).who = g
		run.bubble(g, GameData.catalog.hero(g.id).help_line, 2.4)
		run.after(0.85, func() -> void: _help_attack(run, g, titan))
		run.after(3.2, func() -> void:
			if run.guest == g:
				run.event(&"blink", g.pos, 12.0)
				run.guest = null))


static func _help_attack(run: Run, g: Mate, titan: Foe) -> void:
	if titan.hp <= 0:
		return
	g.act(&"cast", 0.5, Geo.angle(g.pos, titan.pos))
	for i: int in range(1, 8):
		run.after(i * 0.06, func() -> void: run.event(&"spike" if g.id == &"prisma" else &"zap", g.pos.lerp(titan.pos, i / 7.0), 28.0))
	run.after(0.42, func() -> void:
		if titan.hp <= 0:
			return
		run.cancel(titan)
		titan.stun = 2.6
		run.hit(titan, 300.0, &"assist")
		run.event(&"break", titan.pos, 40.0).text = "¡AHORA!")


# ---------- el Titán ----------

static func _boss(run: Run, e: Foe) -> void:
	var h: Hero = run.hero
	var rage: bool = e.raged or e.hp < e.max_hp * run.rage_at
	var dir: float = Geo.angle(e.pos, h.pos)
	var t: float = 0.6 if rage else 0.78
	if rage and not e.raged:   # segunda fase: grito, onda y refuerzos
		e.raged = true
		e.pattern = 0
		e.wait = 1.5
		e.attack = 1.0
		run.event(&"rage", e.pos, 150.0)
		run.freeze = 0.12
		var kinds: Array[StringName] = [&"drone", &"bomb", &"drone"]
		for i: int in 3:
			run.spawn(Sim.Spec.new(kinds[i], false, false, true), RoomFactory.SPAWNS[[0, 3, 1][i]], 0.8 + i * 0.15)
		rival_help(run, e)
		return
	var cycle: Array[StringName] = [&"volley", &"rush", &"slam", &"triple"]
	if rage:
		cycle = [&"volley", &"rush", &"rain", &"slam", &"spiral", &"rush", &"triple"]
	var move: StringName = cycle[e.pattern % cycle.size()]
	e.pattern += 1
	match move:
		&"volley":
			run.volley(e, 7 if rage else 5, 0.22, 195.0)
		&"rush":
			var to: Vector2 = Geo.clamp_arena(Geo.point(e.pos, dir, minf(Geo.dist(e.pos, h.pos) + 70.0, 400.0)))
			var time: float = Geo.dist(e.pos, to) / 710.0
			run.warn(&"line", e, e.pos, 25.0, t, func() -> void:
				e.direction = Geo.angle(e.pos, to)
				e.rush = time
				e.attack = 1.0
				run.event(&"shoot", e.pos, 25.0, 0, to), to)
			e.wait = t + time + 0.22
		&"slam":
			run.strike(e, e.pos, 96.0, t, 21, 16 if rage else 12)
			e.wait = t + 0.7
		&"triple":
			var at: Vector2 = h.pos
			run.strike(e, at, 58.0, t, 16)
			for s: float in [-1.0, 1.0]:
				run.strike(e, Geo.clamp_arena(Geo.point(at, dir + s * PI / 2.0, 98.0)), 52.0, t + 0.24, 16)
			e.wait = t + 0.75
		&"rain":
			for i: int in 8:
				run.strike(e, _rain_spot(run, i), 40.0, 0.85 + i * 0.13, 15)
			e.wait = 2.1
		&"spiral":
			for k: int in 4:
				run.after(0.35 + k * 0.28, func() -> void:
					if e.hp <= 0:
						return
					e.attack = 1.0
					run.event(&"shoot", e.pos, 10.0)
					for i: int in 12:
						run.bullet(&"enemy", e.pos, TAU * i / 12.0 + k * 0.17, 128.0, 5.0, 11.0))
			e.wait = 1.9
