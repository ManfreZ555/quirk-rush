class_name Arsenal
extends RefCounted
## Con qué pega el héroe: combos, disparos, lanzas, especial y pulso, según su estilo,
## su técnica y sus módulos. `Run` decide cuándo toca atacar; aquí está cómo se ataca.

class Swing:
	var damage: float
	var cd: float
	var reach: float
	var half: float
	var push: float
	var heavy: bool

	func _init(p_damage: float, p_cd: float, p_reach: float, p_half: float, p_push: float, p_heavy: bool = false) -> void:
		damage = p_damage
		cd = p_cd
		reach = p_reach
		half = p_half
		push = p_push
		heavy = p_heavy

const LUNGE_TIME: float = 0.26        ## Atacar tan pronto tras una esquiva embiste.
const LANCE_WAIT: PackedFloat64Array = [0.25, 0.25, 0.46, 0.34]
const SPIKE_STOP: float = 0.04
const ECHO_WAIT: float = 0.55
const STREAK_STEP: float = 0.05       ## Módulo Racha: daño por golpe acertado, tope y duración.
const STREAK_MAX: int = 8
const STREAK_TIME: float = 2.0
const FAR: float = 260.0              ## Distancia a la que Tiro largo hace todo su daño.
const CHARGE_TIME: float = 0.2        ## Embestida.

static var _lunge := Swing.new(30.0, 0.3, 82.0, 0.75, 190.0, true)
## Combo de cada técnica de puños; el último golpe es el remate.
static var _combos: Dictionary[StringName, Array] = {
	&"": [Swing.new(18.0, 0.24, 58.0, 1.05, 70.0), Swing.new(18.0, 0.24, 58.0, 1.05, 70.0), Swing.new(36.0, 0.42, 68.0, 1.3, 330.0, true)],
	&"torbellino": [
		Swing.new(11.0, 0.15, 56.0, 0.95, 35.0), Swing.new(11.0, 0.15, 56.0, 0.95, 35.0), Swing.new(11.0, 0.15, 56.0, 0.95, 35.0), Swing.new(11.0, 0.15, 56.0, 0.95, 35.0),
		Swing.new(30.0, 0.36, 66.0, 1.25, 300.0, true)],
	&"martillo": [Swing.new(36.0, 0.5, 72.0, 1.6, 260.0, true), Swing.new(54.0, 0.6, 80.0, 2.3, 420.0, true)],
}

var technique: StringName = &""
var rank: int = 0
var wait: float = 0.0          ## Lo que falta para poder atacar otra vez.
var combo: int = 0
var combo_time: float = 0.0
var charging: bool = false     ## En plena Embestida.

var _value: float = 0.0
var _hand: bool = false
var _count: int = 0            ## Disparos hechos, para la Carga explosiva.
var _heat: float = 0.0         ## Motor caliente, de 0 a 1.
var _streak: int = 0
var _streak_time: float = 0.0
var _touched: Dictionary[Foe, bool] = {}


func equip(id: StringName, p_rank: int) -> void:
	var data: TechniqueData = GameData.catalog.technique(id)
	technique = id if data else &""
	rank = clampi(p_rank, 1, data.max_rank()) if data else 0
	_value = float(data.value(rank)) if data else 0.0


## Fuerza de la técnica si es la que llevas; 0 si no.
func power_of(id: StringName) -> float:
	return _value if technique == id else 0.0


func advance(dt: float) -> void:
	wait = maxf(0.0, wait - dt)
	combo_time = maxf(0.0, combo_time - dt)
	if combo_time == 0.0:
		combo = 0
	_streak_time = maxf(0.0, _streak_time - dt)
	if _streak_time == 0.0:
		_streak = 0
	if wait == 0.0:
		_heat = maxf(0.0, _heat - dt * 1.5)


func attack(run: Run, aim: float) -> void:
	match run.style:
		&"punos": _swing(run, aim)
		&"canon": _shoot(run, aim)
		&"prisma": _lance(run, aim)


# ---------- puños ----------

func _swing(run: Run, aim: float) -> void:
	var h: Hero = run.hero
	var list: Array = _combos.get(technique, _combos[&""])
	var burst: bool = h.since_dash < LUNGE_TIME
	var last: bool = not burst and combo == list.size() - 1
	var id: int = 3 if burst else 2 if last else combo % 2
	var s: Swing = _lunge if burst else list[combo]
	var long: bool = run.perks.has(&"reach")
	var reach: float = s.reach * (1.35 if long else 1.0)
	var dmg: float = s.damage * (1.15 if long else 1.0) * run.attack_power * (1.0 + power_of(&"martillo") / 100.0) * (1.0 + _streak * STREAK_STEP)
	wait = s.cd / run.haste / (1.0 + power_of(&"torbellino") / 100.0)
	combo_time = wait + 0.4
	combo = 1 if burst else (combo + 1) % list.size()
	h.act(&"lunge" if burst else &"heavy" if s.heavy else [&"jab", &"cross"][id], 0.4 if s.heavy else minf(0.27, wait + 0.05), aim)
	h.attack = 1.0
	h.push = 300.0 if burst else 230.0 if s.heavy else 150.0
	h.push_dir = aim
	var near: float = INF
	for e: Foe in run.enemies:
		near = minf(near, Geo.dist(h.pos, e.pos) - e.radius)
	if near < 26.0:
		h.push *= 0.25
	var ev: Sim.Event = run.event(&"swing", h.pos, reach, 1 if s.heavy else 0, Geo.point(h.pos, aim, reach))
	ev.half = s.half
	ev.side = -1 if id == 1 else 1
	var landed: bool = false
	for e: Foe in run.enemies.duplicate():
		if e.hp > 0 and _in_cone(h.pos, e.pos, e.radius, aim, reach, s.half):
			landed = true
			run.hit(e, dmg, &"attack", s.heavy, id)
			run.on_attack(e)
			run.shove(e, Geo.angle(h.pos, e.pos), s.push * (1.6 if run.has(&"contrapeso_attack") else 1.0), s.heavy)
	for p: Sim.Prop in run.props:
		if p.kind == &"barrel" and _in_cone(h.pos, p.pos, p.r, aim, reach, s.half):
			run.light(p)
	if s.heavy:
		var kept: Array[Sim.Shot] = []
		for b: Sim.Shot in run.shots:
			if b.kind != &"enemy" or not _in_cone(h.pos, b.pos, 8.0, aim, reach, s.half):
				kept.append(b)
		run.shots = kept
		if landed:
			run.freeze = maxf(run.freeze, 0.05)
	if landed and run.perks.has(&"racha"):
		_streak = mini(STREAK_MAX, _streak + 1)
		_streak_time = STREAK_TIME
	if last:
		_finish_combo(run, aim, landed)


## Lo que añaden los módulos al remate.
func _finish_combo(run: Run, aim: float, landed: bool) -> void:
	var h: Hero = run.hero
	if run.perks.has(&"split"):
		for a: float in [-0.24, 0.0, 0.24]:
			run.bullet(&"wave", h.pos, aim + a, 340.0, 8.0, 16.0 * run.attack_power, 0)
	if run.perks.has(&"vendas") and landed:
		run.heal(1)
	if run.perks.has(&"grieta"):
		var at: Vector2 = Geo.clamp_arena(Geo.point(h.pos, aim, 46.0))
		run.after(0.1, func() -> void:
			run.event(&"quake", at, 56.0)
			run.blast(at, 56.0, 22.0 * run.attack_power, &"blast"))


static func _in_cone(from: Vector2, p: Vector2, extra: float, aim: float, reach: float, half: float) -> bool:
	var d: float = Geo.dist(from, p)
	if d > reach + extra:
		return false
	return d < extra + 12.0 or absf(Geo.turn(aim, Geo.angle(from, p))) < half + extra / maxf(d, 20.0) * 0.6


# ---------- cañón ----------

func _shoot(run: Run, aim: float) -> void:
	var h: Hero = run.hero
	var split: bool = run.perks.has(&"split")
	var mul: float = run.attack_power * (1.2 if run.perks.has(&"pierce") else 1.0)
	_hand = not _hand
	h.act(&"shootA" if _hand else &"shootB", 0.2, aim)
	h.attack = 1.0
	_count += 1
	match technique:
		&"dispersion":
			wait = 0.44
			var n: int = 7 if split else 5
			for i: int in n:
				var a: float = (i - (n - 1) / 2.0) * 0.15
				_fire(run, aim + a, 440.0, 5.0, 9.0 * mul * (1.0 + _value / 100.0), i == n / 2).life = 0.3
		&"largo":
			wait = 0.55
			for a: float in ([0.0, -0.16, 0.16] if split else [0.0]):
				var s: Sim.Shot = _fire(run, aim + a, 640.0, 7.0, 23.0 * mul * (0.5 if a else 1.0), a == 0.0)
				s.pierce = true
				s.far_power = _value / 100.0
			h.push = 90.0
			h.push_dir = aim + PI
		_:
			wait = 0.22
			for a: float in ([0.0, -0.21, 0.21] if split else [0.0]):
				var s: Sim.Shot = _fire(run, aim + a, 365.0, 5.0 if a else 6.0, 13.0 * mul * (0.5 if a else 1.0), a == 0.0)
				if technique == &"rebote":
					s.bounces = 2
					s.bounce_power = _value / 100.0
	wait /= run.haste
	if run.perks.has(&"cadencia"):
		wait /= 1.0 + 0.5 * _heat
		_heat = minf(1.0, _heat + wait * 0.5)
	run.event(&"punch", h.pos, 6.0, 0, Geo.point(h.pos, aim, 100.0))


func _fire(run: Run, dir: float, speed: float, r: float, dmg: float, main: bool) -> Sim.Shot:
	var s: Sim.Shot = run.bullet(&"punch", run.hero.pos, dir, speed, r, dmg, 0 if run.perks.has(&"pierce") else 1)
	s.homing = run.perks.has(&"guia")
	if main and run.perks.has(&"explosivo") and _count % 6 == 0:
		s.blast = 30.0 * run.attack_power
		s.r += 2.0
	return s


# ---------- cristal ----------

## Dos lanzas que atraviesan y un remate de púas que brotan del suelo.
func _lance(run: Run, aim: float) -> void:
	var h: Hero = run.hero
	var burst: bool = h.since_dash < LUNGE_TIME
	var id: int = 3 if burst else combo
	var mul: float = run.attack_power
	wait = LANCE_WAIT[id] / run.haste
	combo_time = wait + 0.4
	combo = 1 if burst else (combo + 1) % 3
	h.attack = 1.0
	h.push = 90.0 if id < 2 else 40.0
	h.push_dir = aim
	if id >= 2:
		run.arm_stop(&"spike")
	if id == 3:
		h.act(&"slam", 0.4)
		_spikes(run, h.pos, 62.0, 24.0 * mul, 0.06, true)
		return
	if id == 2:
		h.act(&"cast", 0.4, aim)
		for a: float in ([-0.5, 0.0, 0.5] if run.perks.has(&"split") else [0.0]):
			for i: int in 3:
				_spikes(run, Geo.point(h.pos, aim + a, 40.0 + i * 36.0), 25.0, 18.0 * mul, 0.05 + i * 0.06, i == 1)
		return
	h.act(&"cross" if id else &"jab", 0.27, aim)
	var long: bool = run.perks.has(&"lanza")
	if long:
		mul *= 1.3
	_stab(run, aim, mul, long, id)
	if run.perks.has(&"filo"):
		run.after(0.1, func() -> void: _stab(run, aim, mul * 0.6, long, 1 - id))


## Una lanza: clavada o, con la técnica Jabalina, arrojada.
func _stab(run: Run, aim: float, mul: float, long: bool, id: int) -> void:
	if technique == &"jabalina":
		var s: Sim.Shot = run.bullet(&"shard", Geo.point(run.hero.pos, aim, 14.0), aim, 470.0, 11.0 if long else 9.0, _value * mul, 0)
		s.life = 0.5 if long else 0.38
	else:
		_thrust(run, aim, 125.0 if long else 96.0, 15.0 * mul, id)


func _thrust(run: Run, aim: float, reach: float, dmg: float, id: int) -> void:
	var from: Vector2 = run.hero.pos
	var to: Vector2 = Geo.point(from, aim, reach)
	var ev: Sim.Event = run.event(&"lance", from, reach, 0, to)
	ev.dir = aim
	ev.side = -1 if id else 1
	for e: Foe in run.enemies.duplicate():
		if e.hp > 0 and Geo.segment_dist(e.pos, from, to) < e.radius + 9.0:
			run.hit(e, dmg, &"attack", false, id)
			run.on_attack(e)
			run.shove(e, aim, 60.0, false)
	for p: Sim.Prop in run.props:
		if p.kind == &"barrel" and Geo.segment_dist(p.pos, from, to) < p.r + 6.0:
			run.light(p)


## Púas del combo: con la técnica Eco brotan dos veces.
func _spikes(run: Run, at: Vector2, r: float, dmg: float, delay: float, proc: bool) -> void:
	erupt(run, at, r, dmg, delay, proc)
	if technique == &"eco":
		erupt(run, at, r, dmg * _value / 100.0, delay + ECHO_WAIT, false)


func erupt(run: Run, at: Vector2, r: float, dmg: float, delay: float, proc: bool) -> void:
	run.after(delay, func() -> void:
		var spot: Vector2 = Geo.clamp_arena(at)
		run.event(&"spike", spot, r)
		run.drop_enemy_shots(spot, r)
		for e: Foe in run.blast(spot, r, dmg, &"attack", true, 2):
			run.stop_once(&"spike", SPIKE_STOP)
			if proc:
				run.on_attack(e)
			run.shove(e, Geo.angle(run.hero.pos, e.pos), 210.0 * (1.6 if run.has(&"contrapeso_attack") else 1.0), true)
		for p: Sim.Prop in run.props:
			if p.kind == &"barrel" and Geo.dist(spot, p.pos) < r + p.r:
				run.light(p))


# ---------- especial, pulso y esquiva ----------

func special(run: Run, aim: float) -> void:
	var h: Hero = run.hero
	var mul: float = (1.0 + run.val(&"contrapeso_special") / 100.0) * (1.0 + run.gift(&"empuje") / 100.0)
	var fan: bool = run.perks.has(&"burst")
	h.cd_special = h.max_special
	h.attack = 1.0
	run.arm_stop(&"special")
	if technique == &"embestida":
		h.cd_special *= 0.75
		_touched.clear()
		charging = true
		run.launch(aim, CHARGE_TIME)
		h.act(&"lunge", CHARGE_TIME + 0.16, aim)
		run.event(&"charge", h.pos, 0.0, 0, Geo.point(h.pos, aim, 120.0))
		for a: float in ([-0.32, 0.0, 0.32] if fan else []):
			run.bullet(&"special", h.pos, aim + a, 385.0, 15.0, 27.0 * mul, 0)
		return
	h.act(&"cast", 0.36, aim)
	for a: float in ([-0.32, 0.0, 0.32] if fan else [0.0]):
		run.bullet(&"special", h.pos, aim + a, 385.0, 15.0, 54.0 * mul, 0)
	run.event(&"special", h.pos, 15.0, 0, Geo.point(h.pos, aim, 100.0))


## Embestida: golpea una vez a cada rival que atraviesa.
func plow(run: Run, dir: float) -> void:
	var h: Hero = run.hero
	var dmg: float = _value * (1.0 + run.val(&"contrapeso_special") / 100.0) * (1.0 + run.gift(&"empuje") / 100.0)
	for e: Foe in run.enemies.duplicate():
		if e.hp <= 0 or _touched.has(e) or Geo.dist(h.pos, e.pos) > e.radius + 24.0:
			continue
		_touched[e] = true
		run.hit(e, dmg, &"special")
		run.stop_once(&"special", Run.SPECIAL_STOP)
		run.on_special(e)
		run.shove(e, dir, 260.0, true)
	for p: Sim.Prop in run.props:
		if p.kind == &"barrel" and Geo.dist(h.pos, p.pos) < p.r + 14.0:
			run.light(p)


func pulse(run: Run) -> void:
	var h: Hero = run.hero
	var r: float = 102.0 * (1.4 if run.perks.has(&"storm") else 1.0) * (1.25 if run.has(&"contrapeso_shock") else 1.0)
	h.cd_shock = h.max_shock
	h.attack = 1.0
	h.act(&"slam", 0.42)
	run.event(&"shock", h.pos, r)
	run.drop_enemy_shots(h.pos, r)
	var struck: Array[Foe] = run.push_all(h.pos, r, 38.0 * (1.0 + run.gift(&"oleaje") / 100.0), 360.0, &"shock")
	if not struck.is_empty():
		run.freeze = maxf(run.freeze, Run.PULSE_STOP)
	for e: Foe in struck:
		run.on_pulse(e)
	if run.perks.has(&"corona"):
		for i: int in 8:
			erupt(run, Geo.point(h.pos, i * TAU / 8.0, 74.0), 28.0, 36.0 * run.attack_power, 0.12, false)


## Técnica Reflejo: la esquiva deja un cristal que estalla. Hace daño, pero no frena ni borra balas.
func leave_mirror(run: Run, at: Vector2) -> void:
	if technique != &"reflejo":
		return
	run.after(0.4, func() -> void:
		run.event(&"spike", at, 48.0)
		run.blast(at, 48.0, _value * run.attack_power, &"attack"))


## Módulo Coraza de púas.
func retaliate(run: Run) -> void:
	if run.perks.has(&"coraza"):
		erupt(run, run.hero.pos, 80.0, 60.0 * run.attack_power, 0.05, false)
