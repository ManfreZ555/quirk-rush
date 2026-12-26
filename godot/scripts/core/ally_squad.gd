class_name AllySquad
extends RefCounted
## Refuerzos: el compañero de clase que llamas y lo que hace cada uno.


static func call_ally(run: Run) -> void:
	var h: Hero = run.hero
	if run.call_wait > 0.0 or run.helper or run.stage != &"fight" or run.enemies.is_empty() or run.price(&"silencio"):
		run.event(&"denied", h.pos, 0.0, 0, h.pos).src = &"ally"
		return
	var side: int = -1 if h.pos.x > 320.0 else 1
	var g := Mate.new(&"ally", run.ally, Geo.clamp_arena(Vector2(h.pos.x + side * 46.0, h.pos.y + 3.0)), -side)
	run.helper = g
	run.call_wait = run.call_time
	run.stats.calls += 1
	run.add_flair(&"ally", 9.0)
	run.event(&"assist", g.pos, 60.0).who = g
	run.bubble(g, run.dice.pick(GameData.catalog.ally(run.ally).lines), 1.9)
	match g.id:
		&"cometa": _plan_cometa(run, g)
		&"farol": _plan_farol(run, g)
		&"tinta": _plan_tinta(run, g)
		&"tictac": _plan_tictac(run, g)


static func update(run: Run, dt: float) -> void:
	if run.stage == &"fight" and not run.enemies.is_empty() and not run.helper:
		run.call_wait = maxf(0.0, run.call_wait - dt)
	if run.buffer[&"ally"] > 0.0:
		run.buffer[&"ally"] = 0.0
		call_ally(run)
	run.stasis = maxf(0.0, run.stasis - dt)
	if run.halo:
		_update_halo(run, dt)
	var g: Mate = run.helper
	if not g:
		return
	g.t += dt
	g.advance_pose(dt)
	while not g.plan.is_empty() and g.t >= g.plan[0].t:
		var cue: Sim.Cue = g.plan.pop_front()
		cue.run.call()
	var fighting: bool = run.stage == &"fight"
	if g.t > GameData.catalog.ally(g.id).stay or (not fighting and g.t > 0.8 and g.plan.is_empty()) or run.stage == &"finale":
		run.event(&"blink", g.pos, 12.0)
		g.plan.clear()
		run.helper = null


## El rival vivo más cercano al héroe. Con `unmarked`, prefiere a los que no tienen tinta.
static func _nearest(run: Run, unmarked: bool = false) -> Foe:
	var best: Foe = null
	var best_score: float = INF
	for e: Foe in run.enemies:
		if e.hp <= 0:
			continue
		var score: float = Geo.dist(run.hero.pos, e.pos) + (10000.0 if unmarked and e.inked > 0.0 else 0.0)
		if score < best_score:
			best_score = score
			best = e
	return best


static func _plan_cometa(run: Run, g: Mate) -> void:
	for t: float in [0.55, 1.35, 2.15]:
		g.plan.append(Sim.Cue.new(t, func() -> void: _gust(run, g)))


static func _gust(run: Run, g: Mate) -> void:
	var e: Foe = _nearest(run)
	var dir: float = Geo.angle(g.pos, e.pos) if e else (0.0 if g.facing > 0 else PI)
	g.facing = -1 if cos(dir) < 0.0 else 1
	g.act(&"cast", 0.5, dir)
	run.event(&"gale", g.pos, 235.0).dir = dir
	var kept: Array[Sim.Shot] = []
	for s: Sim.Shot in run.shots:
		if s.kind != &"enemy" or not _in_gust(g.pos, dir, s.pos):
			kept.append(s)
	run.shots = kept
	for o: Foe in run.enemies.duplicate():
		if o.hp > 0 and _in_gust(g.pos, dir, o.pos):
			run.hit(o, 15.0, &"assist")
			run.shove(o, dir, 430.0, true)


static func _in_gust(from: Vector2, dir: float, p: Vector2) -> bool:
	var d: float = Geo.dist(from, p)
	return (d < 235.0 and absf(Geo.turn(dir, Geo.angle(from, p))) < 0.62) or d < 34.0


static func _plan_farol(run: Run, g: Mate) -> void:
	g.plan.append(Sim.Cue.new(0.45, func() -> void:
		g.act(&"slam", 0.5)
		run.halo = Sim.Halo.new()
		run.halo.pos = run.hero.pos
		run.event(&"halo", run.halo.pos, 84.0)))


static func _update_halo(run: Run, dt: float) -> void:
	var q: Sim.Halo = run.halo
	var h: Hero = run.hero
	q.t -= dt
	q.tick -= dt
	var kept: Array[Sim.Shot] = []
	for s: Sim.Shot in run.shots:
		if s.kind != &"enemy" or Geo.dist(s.pos, q.pos) > q.r:
			kept.append(s)
		else:
			run.event(&"spark", s.pos, 5.0)
	run.shots = kept
	if q.tick <= 0.0:
		q.tick = 0.5
		if Geo.dist(h.pos, q.pos) < q.r and q.healed < 8 and h.hp < h.max_hp:
			q.healed += 1
			run.heal(1)
		for e: Foe in run.enemies.duplicate():
			if e.hp > 0 and Geo.dist(e.pos, q.pos) < q.r + e.radius:
				run.hit(e, 5.0, &"assist")
	if q.t <= 0.0 or run.stage != &"fight":
		run.halo = null


static func _plan_tinta(run: Run, g: Mate) -> void:
	for i: int in 4:
		g.plan.append(Sim.Cue.new(0.5 + i * 0.55, func() -> void: _splat(run, g, i)))


static func _splat(run: Run, g: Mate, i: int) -> void:
	var e: Foe = _nearest(run, true)
	if not e:
		return
	var at: Vector2 = e.pos
	g.facing = -1 if at.x < g.pos.x else 1
	g.act(&"cross" if i % 2 else &"heavy", 0.42)
	run.event(&"splat", at, 46.0, 0, g.pos)
	for o: Foe in run.enemies.duplicate():
		if o.hp > 0 and Geo.dist(o.pos, at) < 46.0 + o.radius:
			o.inked = 5.0
			run.hit(o, 16.0, &"assist")


static func _plan_tictac(run: Run, g: Mate) -> void:
	g.plan.append(Sim.Cue.new(0.6, func() -> void:
		g.act(&"power", 0.6)
		run.stasis = 3.0
		run.event(&"stasis", g.pos, 330.0)))
