class_name Run
extends RefCounted
## Una partida completa. No conoce la escena ni la interfaz: recibe los controles
## con `step` y deja avisos en `events` para que otros los conviertan en espectáculo.

class Swing:
	var damage: float
	var cd: float
	var reach: float
	var half: float
	var push: float
	var heavy: bool

	func _init(p_damage: float, p_cd: float, p_reach: float, p_half: float, p_push: float, p_heavy: bool) -> void:
		damage = p_damage
		cd = p_cd
		reach = p_reach
		half = p_half
		push = p_push
		heavy = p_heavy

const ENTER_TIME: float = 0.42   ## Lo que tarda en abrirse el telón de cada sala.
const SUBSTEP: float = 90.0
const SWING_POSES: Array[StringName] = [&"jab", &"cross", &"heavy", &"lunge"]
const LANCE_WAIT: PackedFloat64Array = [0.25, 0.25, 0.46, 0.34]
const BUFFER_TIME: float = 0.13       ## Lo que se recuerda una pulsación que llega pronto.
const FIRE_BUFFER: float = 0.2        ## El ataque, algo más: así cubre la esquiva entera.
const SPECIAL_STOP: float = 0.05      ## Congelación de los golpes fuertes al conectar.
const PULSE_STOP: float = 0.05
const SPIKE_STOP: float = 0.04
const OVERTIME_DAMAGE: int = 3        ## Vida por segundo que quita el Contrarreloj al agotarse.
const FLAIR_REPEAT: PackedFloat64Array = [1.0, 0.75, 0.5, 0.32, 0.2]

static var _swings: Array[Swing] = [
	Swing.new(18.0, 0.24, 58.0, 1.05, 70.0, false), Swing.new(18.0, 0.24, 58.0, 1.05, 70.0, false),
	Swing.new(36.0, 0.42, 68.0, 1.3, 330.0, true), Swing.new(30.0, 0.3, 82.0, 0.75, 190.0, true),
]

var dice: Dice
var phase: StringName = &"playing"   ## playing · offer · won · lost
var stage: StringName = &"enter"     ## enter · fight · loot · doors · exit · finale
var type: StringName = &"fight"
var room: int = 0
var time: float = 0.0
var room_time: float = 0.0
var stage_time: float = 0.0
var kills: int = 0
var credits: int = 0
var cores_won: int = 0
var hero := Hero.new()
var enemies: Array[Foe] = []
var shots: Array[Sim.Shot] = []
var tells: Array[Sim.Tell] = []
var fires: Array[Sim.Fire] = []
var props: Array[Sim.Prop] = []
var civils: Array[Sim.Civil] = []
var doors: Array[Sim.Door] = []
var events: Array[Sim.Event] = []
var offers: Array[Sim.Offer] = []
var pickup: Sim.Pickup = null
var perks: Dictionary[StringName, bool] = {}
var boons: Dictionary[StringName, int] = {}
var met: Dictionary[StringName, bool] = {}
var stats := Sim.Stats.new()
var buffer: Dictionary[StringName, float] = {&"dash": 0.0, &"special": 0.0, &"shock": 0.0, &"ult": 0.0, &"over": 0.0, &"ally": 0.0, &"fire": 0.0}

var style: StringName = &"punos"
var levels: Dictionary = {}
var oath: Dictionary[StringName, int] = {}   ## Juramento de Héroe: condición → rango.
var charm: StringName = &""           ## Amuleto elegido en la base.
var charm_used: bool = false          ## Los amuletos de un solo uso ya han actuado.
var support: float = 0.0              ## Modo Apoyo: parte del daño que se perdona.
var time_left: float = INF            ## Segundos del Contrarreloj; INF si no hay límite.
var strength: float = 0.0
var luck: int = 0
var freeze: float = 0.0
var slow: float = 0.0
var fade: float = 1.0
var flair: float = 0.0
var rank: int = 0
var guest: Mate = null
var helped: bool = false
var ally: StringName = &"cometa"
var helper: Mate = null
var call_wait: float = 0.0
var halo: Sim.Halo = null
var stasis: float = 0.0
var corpse: Foe = null

var door: Sim.Door
var next_door: Sim.Door
var hard: bool = false
var rescue: bool = false
var rescue_time: float = 0.0
var rescue_seen: int = 0
var hazard: float = 0.0
var room_hurt: bool = false
var boss_name: String = ""
var packs: Array[Array] = []
var pack: int = 0
var total: int = 0
var remaining: int = 0

var rival_id: StringName:
	get: return &"rush" if hero_id == &"prisma" else &"prisma"
var hero_id: StringName:
	get: return GameData.catalog.style(style).hero
var offer: Sim.Offer:
	get: return offers.back() if not offers.is_empty() else null
var zone: int:
	get: return 2 if type == &"boss" else 3 if type == &"duel" else 1 if room >= 5 else 0
var foe_damage: float:
	get: return (1.25 + (room - 1) * 0.075) * (1.0 + vow(&"golpes") / 100.0)
var rage_at: float:   ## Parte de la vida a la que se enfurecen el rival y el Titán.
	get: return vow(&"titan") / 100.0 if oath.has(&"titan") else 0.5
var call_time: float:
	get: return GameData.CALL_TIME / (1.0 + charm_value(&"silbato") / 100.0)
var haste: float:
	get: return (1.4 if perks.has(&"speed") else 1.0) * (1.2 if hero.over else 1.0)
var attack_power: float:
	get: return 1.0 + val(&"nevada_attack") / 100.0 + val(&"contrapeso_attack") / 100.0

var _cues: Array[Sim.Cue] = []
var _reward: Sim.Reward
var _shop: Sim.Offer
var _kiosk_wait: bool = false
var _boss_max: float = 1.0
var _flair_keys: Array[StringName] = []
var _fire_cd: float = 0.0
var _combo: int = 0
var _combo_time: float = 0.0
var _dash_dir: float = 0.0
var _dash_gap: float = 0.0
var _hand: bool = false
var _fire_held: bool = false
var _stops: Dictionary[StringName, bool] = {}   ## Golpes lanzados que aún pueden congelar la acción.
var _overtime: float = 0.0
var _heal_rest: float = 0.0


# ---------- crear, guardar y continuar ----------

static func create(p_style: StringName, p_levels: Dictionary, p_oath: Dictionary[StringName, int], p_met: Array, p_ally: StringName, p_dice: Dice = null, p_charm: StringName = &"") -> Run:
	var run := Run.new()
	run._setup(p_style, p_levels, p_oath, p_met, p_ally, p_dice, p_charm)
	var ids: Array[StringName] = []
	for m: MentorData in GameData.catalog.mentors:
		ids.append(m.id)
	var first: StringName = run.dice.pick(ids)
	if run.charm_mentor():
		first = run.charm_mentor()
	run.enter_room(Sim.Door.new(&"fight", Sim.Reward.new(&"boon", first)))
	return run


func _setup(p_style: StringName, p_levels: Dictionary, p_oath: Dictionary[StringName, int], p_met: Array, p_ally: StringName, p_dice: Dice, p_charm: StringName) -> void:
	dice = p_dice if p_dice else Dice.new()
	style = p_style
	levels = p_levels
	oath = p_oath.duplicate()
	charm = p_charm if GameData.catalog.charm(p_charm) else &""
	ally = p_ally if GameData.catalog.ally(p_ally) else &"cometa"
	for id: Variant in p_met:
		met[StringName(id)] = true
	strength = _level("fuerza") * 0.05
	luck = _level("contactos")
	credits = _level("ahorros") * 35 + charm_value(&"vale")
	hero.max_hp = 100 + _level("vida") * 10
	hero.hp = hero.max_hp
	hero.max_dashes = 1 + _level("reflejos")
	hero.dashes = hero.max_dashes
	hero.charge = minf(100.0, _level("chispa") * 50.0)
	hero.lives = _level("segunda")
	hero.pos = Vector2(320.0, 262.0)


func _level(id: String) -> int:
	return int(levels.get(id, 0))


## Datos para continuar otro día desde la sala actual.
func snapshot() -> Dictionary:
	var h: Hero = hero
	return {
		"v": 1, "ally": String(ally), "call": call_wait, "style": String(style), "oath": Oath.write(oath), "charm": String(charm), "charm_used": charm_used, "levels": levels.duplicate(),
		"met": met.keys().map(func(id: StringName) -> String: return String(id)),
		"door": {"type": String(door.type), "reward": String(door.reward.type), "mentor": String(door.reward.mentor), "hard": door.hard, "rescue": door.rescue},
		"room": room - 1, "credits": credits, "cores": cores_won, "time": time, "kills": kills, "rescue_seen": rescue_seen, "stats": stats.to_dict(),
		"boons": boons.keys().map(func(id: StringName) -> Array: return [String(id), boons[id]]),
		"perks": perks.keys().map(func(id: StringName) -> String: return String(id)),
		"hero": {"hp": h.hp, "max_hp": h.max_hp, "lives": h.lives, "charge": h.charge, "limit": h.limit},
	}


## Recupera una partida guardada; devuelve null si los datos no sirven.
static func resume(s: Dictionary) -> Run:
	var d: Dictionary = s.get("door", {})
	var h: Dictionary = s.get("hero", {})
	if int(s.get("v", 0)) != 1 or d.is_empty() or h.is_empty() or not GameData.catalog.style(StringName(s.get("style", ""))):
		return null
	var run := Run.new()
	var sworn: Dictionary[StringName, int] = Oath.read(s["oath"]) if s.has("oath") else Oath.from_threat(int(s.get("threat", 0)))
	run._setup(StringName(s["style"]), s.get("levels", {}), sworn, s.get("met", []), StringName(s.get("ally", "cometa")), null, StringName(str(s.get("charm", ""))))
	run.charm_used = s.get("charm_used") == true
	run.credits = int(s.get("credits", 0))
	run.cores_won = int(s.get("cores", 0))
	run.time = float(s.get("time", 0.0))
	run.kills = int(s.get("kills", 0))
	run.room = clampi(int(s.get("room", 0)), 0, GameData.ROUTE.size() - 1)
	run.call_wait = float(s.get("call", 0.0))
	run.rescue_seen = int(s.get("rescue_seen", 0))
	run.stats.from_dict(s.get("stats", {}))
	for entry: Array in s.get("boons", []):
		if GameData.catalog.boon(StringName(entry[0])):
			run.boons[StringName(entry[0])] = clampi(int(entry[1]), 0, 3)
	for id: String in s.get("perks", []):
		if GameData.catalog.module(StringName(id)):
			run.perks[StringName(id)] = true
	run.hero.max_hp = maxi(1, int(h.get("max_hp", 100)))
	run.hero.hp = clampi(int(h.get("hp", 100)), 1, run.hero.max_hp)
	run.hero.lives = int(h.get("lives", 0))
	run.hero.charge = clampf(float(h.get("charge", 0.0)), 0.0, 100.0)
	run.hero.limit = clampf(float(h.get("limit", 60.0)), 0.0, 100.0)
	if run.perks.has(&"boots"):
		run.hero.max_dash *= 0.5
	if run.perks.has(&"storm"):
		run.hero.max_shock = 3.0
	run.enter_room(Sim.Door.new(StringName(d["type"]), Sim.Reward.new(StringName(d["reward"]), StringName(d["mentor"])), bool(d["hard"])), bool(d["rescue"]))
	return run


## Rompe las referencias cruzadas para que la memoria se libere al terminar.
func dispose() -> void:
	_cues.clear()
	tells.clear()
	enemies.clear()
	shots.clear()
	events.clear()
	helper = null
	guest = null


# ---------- utilidades ----------

func event(kind: StringName, at: Vector2, r: float = 0.0, n: int = 0, to: Vector2 = Vector2.INF) -> Sim.Event:
	var e := Sim.Event.new()
	e.kind = kind
	e.pos = at
	e.to = at if to == Vector2.INF else to
	e.r = r
	e.n = n
	events.append(e)
	return e


func after(t: float, action: Callable) -> void:
	_cues.append(Sim.Cue.new(t, action))


func has(id: StringName) -> bool:
	return boons.has(id)


func val(id: StringName) -> float:
	return GameData.catalog.boon(id).value(boons[id]) if boons.has(id) else 0.0


## Valor de una condición del juramento; 0 si no está activa.
func vow(id: StringName) -> int:
	return GameData.catalog.vow(id).value(oath[id]) if oath.has(id) else 0


## Valor del amuleto, si es el que llevas.
func charm_value(id: StringName) -> int:
	return GameData.catalog.charm(id).value if charm == id else 0


## Mentor al que llama tu amuleto; vacío si no llama a ninguno.
func charm_mentor() -> StringName:
	return GameData.catalog.charm(charm).mentor if charm else &""


func bubble(who: Actor, text: String, t: float = 2.2) -> void:
	var e: Sim.Event = event(&"bubble", who.pos)
	e.who = who
	e.text = text
	e.time = t


func is_aiming(e: Foe) -> bool:
	for t: Sim.Tell in tells:
		if t.owner == e:
			return true
	return false


func mentor_owned(id: StringName) -> bool:
	for b: StringName in boons:
		var data: BoonData = GameData.catalog.boon(b)
		if not data.is_duo() and data.mentors[0] == id:
			return true
	return false


func slot_owner(slot: String, except: StringName) -> BoonData:
	if slot == "passive" or slot == "duo":
		return null
	for id: StringName in boons:
		if id != except and GameData.catalog.boon(id).slot == slot:
			return GameData.catalog.boon(id)
	return null


## Vida del jefe de la sala de 0 a 1, o -1 si no hay jefe.
func boss_ratio() -> float:
	if boss_name.is_empty():
		return -1.0
	var hp: float = 0.0
	var count: int = 0
	for e: Foe in enemies:
		if e.boss:
			hp += e.hp + e.armor
			count += 1
	_boss_max = maxf(_boss_max, hp)
	return hp / _boss_max if count or stage != &"fight" or room_time > 2.0 else 1.0


# ---------- salas ----------

func enter_room(p_door: Sim.Door, p_rescue: bool = false) -> void:
	room += 1
	door = p_door
	door.rescue = door.rescue or p_rescue
	_reward = door.reward
	hard = door.hard
	rescue = door.rescue
	type = door.type
	stage = &"enter"
	stage_time = 0.0
	room_time = 0.0
	fade = 1.0
	enemies = []
	shots = []
	tells = []
	fires = []
	_cues = []
	doors = []
	props = []
	civils = []
	pickup = null
	corpse = null
	guest = null
	helper = null
	halo = null
	stasis = 0.0
	room_hurt = false
	pack = 0
	packs = []
	total = 0
	boss_name = ""
	_boss_max = 1.0
	hazard = 0.0
	time_left = _time_limit()
	_overtime = 0.0
	_stops.clear()
	var h: Hero = hero
	h.pos = Vector2(320.0, 225.0 if room == 1 else 286.0)
	h.invuln = 0.6
	h.dashing = 0.0
	h.attack = 0.0
	h.hurt_time = 0.0
	h.dashes = h.max_dashes
	h.push = 0.0
	h.over = false
	h.strain = 0.0
	h.counter = 0.0
	h.limit = maxf(60.0, h.limit)
	h.cd_special = 0.0
	h.cd_shock = 0.0
	h.cd_dash = 0.0
	RoomFactory.fill(self)


## Segundos que da el Contrarreloj en esta sala.
func _time_limit() -> float:
	var base: float = vow(&"reloj")
	if base == 0.0 or type == &"shop":
		return INF
	if type == &"boss":
		return base * 3.0
	if type == &"elite" or type == &"duel":
		return base * 1.5
	return base + (25.0 if rescue else 0.0)


func _next_pack() -> void:
	var specs: Array = packs[pack]
	pack += 1
	var spots: PackedVector2Array = RoomFactory.spawn_spots(self)
	for i: int in specs.size():
		var spec: Sim.Spec = specs[i]
		spawn(spec, Vector2(320.0, 138.0) if spec.kind == &"boss" or spec.kind == &"rival" else spots[i], 0.9 + i * 0.12)


func spawn(spec: Sim.Spec, at: Vector2, delay: float) -> void:
	var data: FoeData = GameData.catalog.foe(spec.kind)
	var unique: bool = spec.kind == &"boss" or spec.kind == &"rival"
	var grow: float = (1.0 if unique else 1.0 + (room - 1) * 0.19) * (1.0 + vow(&"dureza") / 100.0)
	var hp: int = roundi(data.hp * grow * (1.7 if spec.boss and not unique else 1.0))
	warn(&"spawn", null, at, data.radius + 7.0, delay, func() -> void: _appear(spec, data, at, hp), at)


func _appear(spec: Sim.Spec, data: FoeData, at: Vector2, hp: int) -> void:
	var e := Foe.new()
	e.kind = spec.kind
	e.pos = at
	e.elite = spec.elite
	e.boss = spec.boss
	e.summoned = spec.summoned
	e.hp = hp
	e.max_hp = hp
	e.max_armor = roundi(hp * 0.5) if spec.elite else 0
	e.armor = e.max_armor
	e.speed = data.speed * (1.0 + room * 0.02)
	e.radius = data.radius
	e.facing = 1 if at.x < hero.pos.x else -1
	e.wait = 1.5 if spec.kind == &"boss" else 0.18
	e.guard = GameData.GUARD if spec.kind == &"escudo" else 0.0
	e.look = Geo.angle(at, hero.pos)
	enemies.append(e)
	if e.kind == &"rival":
		e.id = rival_id
		e.wait = 1.5
		bubble(e, dice.pick(GameData.catalog.hero(e.id).start_lines), 2.6)
	event(&"spawn", at, data.radius)


func _clear_room() -> void:
	tells = []
	_cues = []
	fires = []
	_drop_enemy_shots()
	cores_won += 40 if type == &"boss" else 9 if type == &"elite" or type == &"duel" else 4
	hero.over = false
	if not room_hurt:
		stats.clean += 1
		if type != &"boss":
			credits += 6
			event(&"perfect", hero.pos, 0.0, 6)
	if rank == 4:
		stats.top_rank += 1
	if rank >= 3 and type != &"boss":
		var n: int = 14 if rank == 4 else 8
		credits += n
		event(&"coin", hero.pos, 0.0, n)
	if type == &"boss":
		stats.win = 1
		phase = &"won"
		return
	slow = 0.5
	heal(5 + charm_value(&"farolillo"))
	stage = &"loot"
	stage_time = 0.0
	pickup = Sim.Pickup.new()
	pickup.pos = Vector2(320.0, 145.0) if Geo.dist(hero.pos, Vector2(320.0, 205.0)) < 50.0 else Vector2(320.0, 205.0)
	pickup.reward = _reward
	event(&"clear", hero.pos)


func _open_doors() -> void:
	stage = &"doors"
	stage_time = 0.0
	doors = RoomFactory.doors(self)
	event(&"door", Vector2(320.0, 92.0))


# ---------- recompensas ----------

func _open(p_offer: Sim.Offer) -> void:
	if not p_offer.choices.is_empty():
		offers.append(p_offer)
		phase = &"offer"


func _take(reward: Sim.Reward) -> void:
	var bonus: float = 1.0 if type == &"elite" else 0.7 if hard else 0.0
	match reward.type:
		&"boon":   # la élite entrega además un módulo (se muestra después del don)
			if type == &"elite":
				_open(RoomFactory.module_offer(self))
			_open(RoomFactory.boon_offer(self, reward.mentor, bonus))
		&"module":
			_open(RoomFactory.module_offer(self))
		&"training":
			_open(RoomFactory.training_offer(self))
		&"heart":
			var n: int = 35 if hard else 25
			hero.max_hp += n
			heal(n)
		&"credits":
			var n: int = 110 if hard else 75
			credits += n
			event(&"coin", hero.pos, 0.0, n)
		&"cores":
			var n: int = 20 if hard else 13
			cores_won += n
			event(&"core", hero.pos, 0.0, n)


## Elige una carta de la oferta. Devuelve false si no se pudo.
func choose(i: int) -> bool:
	if phase != &"offer" or i < 0 or i >= offer.choices.size():
		return false
	var c: Sim.Choice = offer.choices[i]
	match offer.kind:
		&"shop":
			return _buy(c)
		&"module":
			add_module(c.module.id)
		_:
			var old: BoonData = slot_owner(c.boon.slot, c.boon.id)
			if old:
				boons.erase(old.id)
			boons[c.boon.id] = c.tier
	close_offer()
	return true


func _buy(c: Sim.Choice) -> bool:
	if c.sold or credits < c.cost:
		return false
	credits -= c.cost
	c.sold = true
	match c.id:
		&"med":
			heal(40)
		&"maxhp":
			hero.max_hp += 20
			heal(20)
		&"boon":
			var ids: Array[StringName] = []
			for m: MentorData in GameData.catalog.mentors:
				ids.append(m.id)
			_open(RoomFactory.boon_offer(self, dice.pick(ids), 0.5))
		&"module":
			_open(RoomFactory.module_offer(self))
	return true


func close_offer() -> void:
	offers.pop_back()
	if offers.is_empty():
		phase = &"playing"


func add_module(id: StringName) -> void:
	perks[id] = true
	match id:
		&"heart":
			hero.max_hp += 30
			heal(roundi(hero.max_hp * 0.5))
		&"boots":
			hero.max_dash *= 0.5
		&"storm":
			hero.max_shock = 3.0


func heal(n: int) -> void:
	var wanted: float = n * (1.0 - vow(&"curas") / 100.0) + _heal_rest   # los decimales se guardan para la próxima
	var whole: int = floori(wanted + 0.0001)
	_heal_rest = maxf(0.0, wanted - whole)
	var k: int = mini(whole, hero.max_hp - hero.hp)
	hero.hp += k
	if k > 0:
		event(&"heal", hero.pos, 0.0, k)


# ---------- bucle ----------

func step(dt: float, input: Sim.Controls) -> void:
	if dt <= 0.0 or phase != &"playing":
		return
	dt = minf(0.1, dt)
	_remember(&"dash", input.dash, dt)
	_remember(&"special", input.special, dt)
	_remember(&"shock", input.shock, dt)
	_remember(&"ult", input.ult, dt)
	_remember(&"over", input.over, dt)
	_remember(&"ally", input.ally, dt)
	_remember(&"fire", input.fire and not _fire_held, dt, FIRE_BUFFER)   # solo al pulsar: soltar el botón corta el combo
	_fire_held = input.fire
	if freeze > 0.0:
		freeze -= dt
		return
	time += dt
	if slow > 0.0:
		slow -= dt
		dt *= 0.35
	var n: int = ceili(dt * SUBSTEP)
	for i: int in n:
		if phase != &"playing":
			break
		_tick(dt / n, input)


## Guarda la pulsación un instante para que no se pierda si llega un pelín pronto.
## Con la acción congelada no caduca.
func _remember(key: StringName, pressed: bool, dt: float, hold: float = BUFFER_TIME) -> void:
	if pressed:
		buffer[key] = hold
	elif freeze <= 0.0:
		buffer[key] = maxf(0.0, buffer[key] - dt)


func _tick(dt: float, input: Sim.Controls) -> void:
	room_time += dt
	stage_time += dt
	if stage == &"enter":
		_update_entrance()
	elif stage == &"exit":
		fade = minf(1.0, stage_time / 0.36)
		if stage_time > 0.36:
			enter_room(next_door)
		return
	_update_hero(dt, input)
	AllySquad.update(self, dt)
	for e: Foe in enemies:
		if e.hp > 0:
			FoeBrain.think(self, e, dt * flow(e))
	_update_shots(dt)
	_update_fires(dt)
	_update_props(dt)
	_update_civils(dt)
	_update_flair(dt)
	for d: Sim.Door in doors:
		d.age += dt
	if guest:
		guest.t += dt
		guest.advance_pose(dt)
	_update_cues(dt)
	_update_tells(dt)
	if hero.hp <= 0:
		_fall()
		return
	match stage:
		&"fight": _update_fight(dt)
		&"finale":
			if stage_time > 3.2:
				_clear_room()
		&"loot": _update_loot()
		&"doors": _update_doors()


func _update_entrance() -> void:
	fade = maxf(0.0, 1.0 - stage_time / ENTER_TIME)
	if stage_time <= ENTER_TIME:
		return
	fade = 0.0
	stage_time = 0.0
	stage = &"fight"
	if type == &"shop":
		pickup = Sim.Pickup.new()
		pickup.pos = Vector2(320.0, 176.0)
		pickup.reward = Sim.Reward.new(&"shop")
		pickup.kiosk = true
		stage = &"loot"


func _update_cues(dt: float) -> void:
	var due: Array[Sim.Cue] = []
	var waiting: Array[Sim.Cue] = []
	for c: Sim.Cue in _cues:
		c.t -= dt
		if c.t <= 0.0:
			due.append(c)
		else:
			waiting.append(c)
	_cues = waiting
	for c: Sim.Cue in due:
		c.run.call()


func _update_tells(dt: float) -> void:
	var alive: Array[Foe] = []
	for e: Foe in enemies:
		if e.hp > 0:
			alive.append(e)
	enemies = alive
	var kept: Array[Sim.Tell] = []
	for t: Sim.Tell in tells:
		if not t.owner or t.owner.hp > 0:
			kept.append(t)
	tells = kept
	for t: Sim.Tell in kept.duplicate():
		t.progress += dt * (pace(t.owner) * flow(t.owner) if t.owner else 1.0) / t.duration
		if t.progress >= 1.0:
			t.resolve.call()
	kept = []
	for t: Sim.Tell in tells:
		if t.progress < 1.0:
			kept.append(t)
	tells = kept


func _update_fight(dt: float) -> void:
	if type == &"boss" and pack > 0 and room_time > 2.0 and not enemies.any(func(e: Foe) -> bool: return e.kind == &"boss"):
		_finale()
		return
	if rescue:
		_update_rescue(dt)
	if remaining <= 0 and not civils.any(func(c: Sim.Civil) -> bool: return c.state == &"trapped"):
		_clear_room()
		return
	if pack < packs.size() and enemies.size() <= 1 and not tells.any(func(t: Sim.Tell) -> bool: return t.kind == &"spawn"):
		_next_pack()
	_update_clock(dt)
	if hazard > 0.0:
		hazard -= dt
		if hazard <= 0.0:
			hazard = 2.1
			var dir: float = dice.roll() * TAU
			var at: Vector2 = Geo.clamp_arena(Geo.point(hero.pos, dir, dice.roll() * 110.0))
			warn(&"bolt", null, at, 34.0, 1.05, func() -> void:
				event(&"zap", at, 34.0)
				blast(at, 34.0, 26.0, &"hazard")
				if Geo.dist(hero.pos, at) < 34.0:
					hurt(9), at)


## Contrarreloj: al agotarse, cada segundo cuesta vida.
func _update_clock(dt: float) -> void:
	time_left -= dt
	if time_left > 0.0:
		return
	_overtime -= dt
	if _overtime <= 0.0:
		_overtime += 1.0
		hero.hp = maxi(0, hero.hp - OVERTIME_DAMAGE)
		event(&"overtime", hero.pos, 0.0, OVERTIME_DAMAGE)


## Rescate: acércate a cada civil hasta liberarlo antes de que se acabe el tiempo.
func _update_rescue(dt: float) -> void:
	rescue_time -= dt
	if hazard <= 0.0:
		hazard = 2.6
	for c: Sim.Civil in civils:
		if c.state != &"trapped":
			continue
		c.helped = Geo.dist(hero.pos, c.pos) < 31.0
		if c.helped:
			c.progress += dt / (0.5 if hero.over else 0.95) * (2.0 if remaining <= 0 else 1.0)
		else:
			c.progress = maxf(0.0, c.progress - dt * 0.3)
		if c.progress >= 1.0:
			c.state = &"free"
			c.t = 0.0
			stats.rescued += 1
			credits += 10
			add_charge(12.0)
			add_flair(&"rescue", 22.0)
			event(&"rescue", c.pos, 30.0, 10)
		elif rescue_time <= 0.0:
			c.state = &"free"
			c.t = 0.0
			event(&"late", c.pos)


func _update_civils(dt: float) -> void:
	for c: Sim.Civil in civils:
		if c.state != &"free":
			continue
		c.t += dt
		if c.t > 0.55:
			c.facing = -1 if c.pos.x < 320.0 else 1
			c.pos.x += c.facing * dt * 150.0
			c.running = true
			if c.pos.x < -10.0 or c.pos.x > 650.0:
				c.state = &"gone"


## El Titán se desmorona: explosiones en cadena antes de dar la victoria.
func _finale() -> void:
	stage = &"finale"
	stage_time = 0.0
	shots = []
	tells = []
	fires = []
	_cues = []
	hero.invuln = 9.0
	slow = 0.8
	for e: Foe in enemies:
		event(&"death", e.pos, e.radius).who = e
	enemies = []
	var c: Vector2 = corpse.pos
	for i: int in 9:
		after(0.25 + i * 0.19, func() -> void:
			var x: float = c.x + dice.roll() * 60.0 - 30.0
			event(&"boom", Vector2(x, c.y + dice.roll() * 16.0 - 6.0), 34.0 + i * 2.0).lift = dice.roll() * 50.0)
	after(2.15, func() -> void:
		event(&"collapse", c, 150.0).who = corpse
		corpse = null
		freeze = 0.1)


func _update_loot() -> void:
	if not pickup:
		_open_doors()
		return
	if stage_time < 0.35 or Geo.dist(hero.pos, pickup.pos) > (34.0 if pickup.kiosk else 24.0):
		return
	event(&"pickup", pickup.pos, 20.0).color = GameData.reward_color(pickup.reward)
	if pickup.kiosk:
		_shop = RoomFactory.shop_offer(self)
		_open(_shop)
		_open_doors()
		_kiosk_wait = true
		return
	var reward: Sim.Reward = pickup.reward
	pickup = null
	_take(reward)


func _update_doors() -> void:
	if pickup and pickup.kiosk:   # la tienda se puede volver a abrir al acercarse de nuevo
		var d: float = Geo.dist(hero.pos, pickup.pos)
		if d < 34.0 and not _kiosk_wait:
			_kiosk_wait = true
			_open(_shop)
		elif d > 48.0:
			_kiosk_wait = false
	if stage_time < 0.45:
		return
	for d: Sim.Door in doors:
		if Geo.dist(hero.pos, d.pos) < 22.0:
			next_door = d
			stage = &"exit"
			stage_time = 0.0
			hero.invuln = 1.0
			event(&"enter", d.pos, 20.0).color = GameData.reward_color(d.reward)
			return


func _fall() -> void:
	var h: Hero = hero
	if h.lives > 0:
		h.lives -= 1
		_stand_up(roundi(h.max_hp * 0.5))
	elif type == &"duel":   # en el Festival se pierde el combate, no la partida
		_lose_duel()
	elif charm == &"cristal" and not charm_used:
		charm_used = true
		_stand_up(charm_value(&"cristal"))
	else:
		h.hp = 0
		phase = &"lost"


func _stand_up(hp: int) -> void:
	var h: Hero = hero
	h.hp = mini(hp, h.max_hp)
	h.invuln = 1.8
	slow = 0.7
	_drop_enemy_shots()
	var kept: Array[Sim.Tell] = []
	for t: Sim.Tell in tells:
		if t.kind == &"spawn":
			kept.append(t)
	tells = kept
	event(&"revive", h.pos, 130.0)
	push_all(h.pos, 130.0, 20.0, 380.0)


func _lose_duel() -> void:
	var h: Hero = hero
	var rival: Foe = null
	for e: Foe in enemies:
		if e.kind == &"rival":
			rival = e
	h.hp = roundi(h.max_hp * 0.35)
	h.invuln = 2.0
	h.over = false
	slow = 0.8
	enemies = []
	tells = []
	_cues = []
	remaining = 0
	room_hurt = true
	if rival:
		guest = Mate.new(&"rival", rival.id, rival.pos, rival.facing, &"stand")
		bubble(guest, GameData.catalog.hero(rival.id).lose_line, 3.0)
	_reward = Sim.Reward.new(&"credits")
	event(&"ko", h.pos, 60.0).who = rival


# ---------- héroe ----------

func _aim(input: Sim.Controls) -> float:
	var h: Hero = hero
	var auto: bool = not input.has_aim or Geo.dist(h.pos, input.aim) < 6.0
	var best: float = INF
	var dir: float = 0.0
	if not auto:
		dir = Geo.angle(h.pos, input.aim)
	elif input.move != Vector2.ZERO:
		dir = atan2(input.move.y / Geo.FLAT, input.move.x)
	elif h.facing != 1:
		dir = PI
	for e: Foe in enemies:
		var d: float = Geo.dist(h.pos if auto else input.aim, e.pos)
		if d < best and (auto or d < e.radius + 13.0):
			best = d
			dir = Geo.angle(h.pos, e.pos)
	return dir


func _use(key: StringName) -> bool:
	if buffer[key] <= 0.0:
		return false
	buffer[key] = 0.0
	return true


## Un golpe fuerte congela la acción una sola vez, aunque alcance a varios.
func _stop_once(key: StringName, t: float) -> void:
	if _stops.erase(key):
		freeze = maxf(freeze, t)


func _update_hero(dt: float, input: Sim.Controls) -> void:
	var h: Hero = hero
	_hero_timers(dt)
	_update_limit(dt)
	var move_dir: float = atan2(input.move.y / Geo.FLAT, input.move.x)
	var aim: float = _aim(input)
	h.moving = input.move != Vector2.ZERO
	if buffer[&"dash"] > 0.0 and h.dashes > 0 and _dash_gap == 0.0:
		buffer[&"dash"] = 0.0
		_dash(move_dir if h.moving else aim)
	if h.dashing > 0.0:
		h.pos = Geo.point(h.pos, _dash_dir, minf(h.dashing, dt) * 600.0)
		h.dashing = maxf(0.0, h.dashing - dt)
		h.facing = -1 if cos(_dash_dir) < 0.0 else 1
		h.moving = true
		h.since_dash = 0.0
		h.pos = Geo.clamp_arena(h.pos)
		collide(h, true)
		if h.dashing == 0.0 and has(&"contrapeso_dash"):
			event(&"quake", h.pos, 60.0)
			push_all(h.pos, 60.0, val(&"contrapeso_dash"), 360.0, &"dash")
		return
	if h.push > 2.0:
		h.pos = Geo.point(h.pos, h.push_dir, h.push * dt)
		h.push *= exp(-dt * 16.0)
	if h.moving:
		var speed: float = (156.0 if perks.has(&"boots") else 130.0) * (1.24 if h.over else 0.7 if h.strain > 0.0 else 1.0)
		h.pos = Geo.point(h.pos, move_dir, dt * speed * (0.55 if style != &"canon" and _fire_cd > 0.06 else 1.0))
	for e: Foe in enemies:
		if e.kind == &"boss":   # el jefe no se queda encima
			var gap: float = 34.0 - Geo.dist(e.pos, h.pos)
			if gap > 0.0:
				h.pos = Geo.point(h.pos, Geo.angle(e.pos, h.pos), gap * minf(1.0, dt * 9.0))
	h.pos = Geo.clamp_arena(h.pos)
	collide(h)
	if input.fire or input.special or input.has_aim:
		h.facing = -1 if cos(aim) < 0.0 else 1
	elif input.move.x != 0.0:
		h.facing = int(signf(input.move.x))
	if h.charge >= 100.0 and _use(&"ult"):
		_ultimate()
	elif h.cd_shock == 0.0 and _use(&"shock"):
		_pulse()
	elif h.cd_special == 0.0 and _use(&"special"):
		_special(aim)
	elif (input.fire or buffer[&"fire"] > 0.0) and _fire_cd == 0.0:
		buffer[&"fire"] = 0.0
		match style:
			&"punos": _swing(aim)
			&"canon": _shoot(aim)
			&"prisma": _lance(aim)


func _hero_timers(dt: float) -> void:
	var h: Hero = hero
	h.cd_special = maxf(0.0, h.cd_special - dt)
	h.cd_shock = maxf(0.0, h.cd_shock - dt)
	if h.dashes < h.max_dashes:
		h.cd_dash -= dt
		if h.cd_dash <= 0.0:
			h.dashes += 1
			h.cd_dash = h.max_dash if h.dashes < h.max_dashes else 0.0
	_fire_cd = maxf(0.0, _fire_cd - dt)
	_dash_gap = maxf(0.0, _dash_gap - dt)
	_combo_time = maxf(0.0, _combo_time - dt)
	if _combo_time == 0.0:
		_combo = 0
	h.invuln = maxf(0.0, h.invuln - dt)
	h.hurt_time = maxf(0.0, h.hurt_time - dt)
	h.attack = maxf(0.0, h.attack - dt / 0.17)
	h.since_dash += dt
	h.advance_pose(dt)
	h.counter = maxf(0.0, h.counter - dt)


## Límite: más poder a cambio de riesgo.
func _update_limit(dt: float) -> void:
	var h: Hero = hero
	if _use(&"over"):
		_toggle_over()
	if h.over:
		h.limit -= dt * 27.0
		if h.limit <= 0.0:
			_backlash()
	elif h.strain > 0.0:
		h.strain -= dt
	else:
		h.limit = minf(100.0, h.limit + dt * (5.0 if stage == &"fight" else 22.0))


func _toggle_over() -> void:
	var h: Hero = hero
	if not h.over:
		if h.limit < 35.0 or h.strain > 0.0 or stage != &"fight":
			event(&"denied", h.pos)
			return
		h.over = true
		event(&"over", h.pos, 70.0)
		h.act(&"power", 0.3)
		return
	h.over = false
	if h.limit <= 24.0:
		h.limit = 28.0
		stats.control += 1
		add_charge(8.0)
		add_flair(&"control", 20.0)
		event(&"control", h.pos, 105.0)
		push_all(h.pos, 105.0, 34.0, 300.0, &"limit")
	else:
		event(&"overoff", h.pos)


func _backlash() -> void:
	var h: Hero = hero
	var n: int = roundi(h.max_hp * 0.1)
	h.over = false
	h.limit = 0.0
	h.strain = 2.4
	h.hp = maxi(1, h.hp - n)
	h.hurt_time = 0.2
	room_hurt = true
	event(&"strain", h.pos, 40.0, n)


func add_charge(n: float) -> void:
	var was: float = hero.charge
	hero.charge = minf(100.0, hero.charge + n)
	if was < 100.0 and hero.charge == 100.0:
		event(&"ready", hero.pos)


## Rango de estilo: variar los golpes sube, recibirlos baja.
func add_flair(key: StringName, n: float) -> void:
	if stage != &"fight":
		return
	var same: int = _flair_keys.count(key)
	_flair_keys.push_front(key)
	if _flair_keys.size() > 4:
		_flair_keys.resize(4)
	flair = minf(100.0, flair + n * FLAIR_REPEAT[same])
	_rerank()


func _rerank() -> void:
	var r: int = 0
	for i: int in GameData.FLAIR_AT.size():
		if flair >= GameData.FLAIR_AT[i] - (5.0 if i <= rank else 0.0):
			r = i
	if r > rank:
		event(&"rank", hero.pos, 0.0, r)
	rank = r


func _update_flair(dt: float) -> void:
	if stage == &"fight" and not enemies.is_empty():
		flair = maxf(0.0, flair - dt * (2.6 + rank * 1.7))
		_rerank()


func _dash(dir: float) -> void:
	var h: Hero = hero
	if h.dashes == h.max_dashes:
		h.cd_dash = h.max_dash
	h.dashes -= 1
	_dash_gap = 0.2
	_dash_dir = dir
	h.pose = null
	h.dodged = false
	h.dashing = 0.14
	h.since_dash = 0.0
	h.push = 0.0
	h.invuln = maxf(h.invuln, 0.26)
	var from: Vector2 = h.pos
	var to: Vector2 = Geo.clamp_arena(Geo.point(from, dir, 84.0))
	event(&"dash", from, 0.0, 0, to)
	if has(&"centella_dash"):
		event(&"zap", from, 46.0)
		blast(from, 46.0, val(&"centella_dash"), &"dash")
	if has(&"fogon_dash"):
		for i: int in 4:
			var fire := Sim.Fire.new()
			fire.pos = Geo.clamp_arena(Geo.point(from, dir, 8.0 + i * 24.0))
			fire.dps = val(&"fogon_dash")
			fires.append(fire)
	if has(&"nevada_dash"):
		event(&"frost", from, 40.0, 0, to)
		for e: Foe in enemies:
			if e.hp > 0 and Geo.segment_dist(e.pos, from, to) < 30.0 + e.radius:
				chill(e, 2.6)
				hit(e, val(&"nevada_dash"), &"dash")


func _swing(aim: float) -> void:
	var h: Hero = hero
	var burst: bool = h.since_dash < 0.26
	var id: int = 3 if burst else _combo
	var s: Swing = _swings[id]
	var long: bool = perks.has(&"reach")
	var reach: float = s.reach * (1.35 if long else 1.0)
	var dmg: float = s.damage * (1.15 if long else 1.0) * attack_power
	_fire_cd = s.cd / haste
	_combo_time = _fire_cd + 0.4
	_combo = 1 if burst else (_combo + 1) % 3
	h.act(SWING_POSES[id], 0.4 if s.heavy else 0.27, aim)
	h.attack = 1.0
	h.push = 300.0 if id == 3 else 230.0 if s.heavy else 150.0
	h.push_dir = aim
	var near: float = INF
	for e: Foe in enemies:
		near = minf(near, Geo.dist(h.pos, e.pos) - e.radius)
	if near < 26.0:
		h.push *= 0.25
	var ev: Sim.Event = event(&"swing", h.pos, reach, 1 if s.heavy else 0, Geo.point(h.pos, aim, reach))
	ev.half = s.half
	ev.side = -1 if id == 1 else 1
	ev.step = id
	var landed: bool = false
	for e: Foe in enemies.duplicate():
		if e.hp > 0 and _in_cone(e.pos, e.radius, aim, reach, s.half):
			landed = true
			hit(e, dmg, &"attack", s.heavy, id)
			_on_attack(e)
			shove(e, Geo.angle(h.pos, e.pos), s.push * (1.6 if has(&"contrapeso_attack") else 1.0), s.heavy)
	for p: Sim.Prop in props:
		if p.kind == &"barrel" and _in_cone(p.pos, p.r, aim, reach, s.half):
			light(p)
	if s.heavy:
		var kept: Array[Sim.Shot] = []
		for b: Sim.Shot in shots:
			if b.kind != &"enemy" or not _in_cone(b.pos, 8.0, aim, reach, s.half):
				kept.append(b)
		shots = kept
		if landed:
			freeze = maxf(freeze, 0.05)
	if perks.has(&"split") and s.heavy and not burst:
		for a: float in [-0.24, 0.0, 0.24]:
			bullet(&"wave", h.pos, aim + a, 340.0, 8.0, 16.0 * attack_power, 0)


func _in_cone(p: Vector2, extra: float, aim: float, reach: float, half: float) -> bool:
	var d: float = Geo.dist(hero.pos, p)
	if d > reach + extra:
		return false
	return d < extra + 12.0 or absf(Geo.turn(aim, Geo.angle(hero.pos, p))) < half + extra / maxf(d, 20.0) * 0.6


## Prisma: dos lanzas que atraviesan y un remate de púas que brotan del suelo.
func _lance(aim: float) -> void:
	var h: Hero = hero
	var burst: bool = h.since_dash < 0.26
	var id: int = 3 if burst else _combo
	var mul: float = attack_power
	_fire_cd = LANCE_WAIT[id] / haste
	_combo_time = _fire_cd + 0.4
	_combo = 1 if burst else (_combo + 1) % 3
	h.attack = 1.0
	h.push = 90.0 if id < 2 else 40.0
	h.push_dir = aim
	if id >= 2:
		_stops[&"spike"] = true
	if id == 3:
		h.act(&"slam", 0.4)
		_erupt(h.pos, 62.0, 24.0 * mul, 0.06, true)
		return
	if id == 2:
		h.act(&"cast", 0.4, aim)
		for a: float in ([-0.5, 0.0, 0.5] if perks.has(&"split") else [0.0]):
			for i: int in 3:
				_erupt(Geo.point(h.pos, aim + a, 40.0 + i * 36.0), 25.0, 18.0 * mul, 0.05 + i * 0.06, i == 1)
		return
	h.act(&"cross" if id else &"jab", 0.27, aim)
	var to: Vector2 = Geo.point(h.pos, aim, 96.0)
	var ev: Sim.Event = event(&"lance", h.pos, 96.0, 0, to)
	ev.dir = aim
	ev.side = -1 if id else 1
	for e: Foe in enemies.duplicate():
		if e.hp > 0 and Geo.segment_dist(e.pos, h.pos, to) < e.radius + 9.0:
			hit(e, 15.0 * mul, &"attack", false, id)
			_on_attack(e)
			shove(e, aim, 60.0, false)
	for p: Sim.Prop in props:
		if p.kind == &"barrel" and Geo.segment_dist(p.pos, h.pos, to) < p.r + 6.0:
			light(p)


func _erupt(at: Vector2, r: float, dmg: float, delay: float, proc: bool) -> void:
	after(delay, func() -> void:
		var spot: Vector2 = Geo.clamp_arena(at)
		event(&"spike", spot, r)
		_drop_enemy_shots(spot, r)
		for e: Foe in blast(spot, r, dmg, &"attack", true, 2):
			_stop_once(&"spike", SPIKE_STOP)
			if proc:
				_on_attack(e)
			shove(e, Geo.angle(hero.pos, e.pos), 210.0 * (1.6 if has(&"contrapeso_attack") else 1.0), true)
		for p: Sim.Prop in props:
			if p.kind == &"barrel" and Geo.dist(spot, p.pos) < r + p.r:
				light(p))


func _shoot(aim: float) -> void:
	var h: Hero = hero
	var pierce: bool = perks.has(&"pierce")
	var dmg: float = (15.6 if pierce else 13.0) * attack_power
	var hits: int = 0 if pierce else 1
	_hand = not _hand
	h.act(&"shootA" if _hand else &"shootB", 0.2, aim)
	h.attack = 1.0
	_fire_cd = 0.22 / haste
	bullet(&"punch", h.pos, aim, 365.0, 6.0, dmg, hits)
	if perks.has(&"split"):
		for a: float in [-0.21, 0.21]:
			bullet(&"punch", h.pos, aim + a, 365.0, 5.0, dmg / 2.0, hits)
	event(&"punch", h.pos, 6.0, 0, Geo.point(h.pos, aim, 100.0))


func _special(aim: float) -> void:
	var h: Hero = hero
	var dmg: float = 54.0 * (1.0 + val(&"contrapeso_special") / 100.0)
	h.cd_special = h.max_special
	h.attack = 1.0
	h.act(&"cast", 0.36, aim)
	_stops[&"special"] = true
	for a: float in ([-0.32, 0.0, 0.32] if perks.has(&"burst") else [0.0]):
		bullet(&"special", h.pos, aim + a, 385.0, 15.0, dmg, 0)
	event(&"special", h.pos, 15.0, 0, Geo.point(h.pos, aim, 100.0))


func _pulse() -> void:
	var h: Hero = hero
	var r: float = 102.0 * (1.4 if perks.has(&"storm") else 1.0) * (1.25 if has(&"contrapeso_shock") else 1.0)
	h.cd_shock = h.max_shock
	h.attack = 1.0
	h.act(&"slam", 0.42)
	event(&"shock", h.pos, r)
	_drop_enemy_shots(h.pos, r)
	var struck: Array[Foe] = push_all(h.pos, r, 38.0, 360.0, &"shock")
	if not struck.is_empty():
		freeze = maxf(freeze, PULSE_STOP)
	for e: Foe in struck:
		if has(&"centella_shock"):
			_chain(e, 2, val(&"centella_shock"))
		if has(&"fogon_shock"):
			_burn(e, val(&"fogon_shock"), 4.0)
		if has(&"nevada_shock"):
			_freeze_foe(e, val(&"nevada_shock"))


func _ultimate() -> void:
	var h: Hero = hero
	h.charge = 0.0
	h.attack = 1.0
	h.act(&"ult", 0.85)
	h.invuln = maxf(0.7, h.invuln)
	freeze = 0.09
	event(&"ult", h.pos, 270.0)
	_drop_enemy_shots()
	push_all(h.pos, 270.0, 190.0, 340.0, &"ult")


# ---------- daño y estados ----------

func push_all(from: Vector2, r: float, dmg: float, force: float, src: StringName = &"shock") -> Array[Foe]:
	var out: Array[Foe] = []
	for e: Foe in enemies.duplicate():
		if e.hp > 0 and Geo.dist(from, e.pos) <= r + e.radius:
			out.append(e)
			if src == &"shock":
				e.slam = val(&"contrapeso_shock")
			hit(e, dmg, src)
			shove(e, Geo.angle(from, e.pos), force, true)
	for p: Sim.Prop in props:
		if p.kind == &"barrel" and Geo.dist(from, p.pos) < r:
			light(p)
	return out


func blast(at: Vector2, r: float, dmg: float, src: StringName, heavy: bool = false, id: int = 0) -> Array[Foe]:
	var out: Array[Foe] = []
	for e: Foe in enemies.duplicate():
		if e.hp > 0 and Geo.dist(at, e.pos) <= r + e.radius:
			hit(e, dmg, src, heavy, id)
			out.append(e)
	return out


func shove(e: Foe, dir: float, force: float, interrupt: bool) -> void:
	if e.hp <= 0 or e.kind == &"boss" or e.armor > 0:
		return
	e.knockback = maxf(e.knockback, force * (0.75 if e.kind == &"brute" else 1.0))
	e.direction = dir
	if interrupt:
		cancel(e)
		e.wait = maxf(e.wait, 0.45)


func cancel(e: Foe) -> void:
	var kept: Array[Sim.Tell] = []
	for t: Sim.Tell in tells:
		if t.owner != e:
			kept.append(t)
	tells = kept


func _on_attack(e: Foe) -> void:
	if has(&"centella_attack"):
		_chain(e, 2, val(&"centella_attack"))
	if has(&"fogon_attack"):
		_burn(e, val(&"fogon_attack"), 3.0)
	if has(&"nevada_attack"):
		chill(e, 2.0)


func _on_special(e: Foe) -> void:
	if has(&"centella_special"):
		_chain(e, 3, val(&"centella_special"))
	if has(&"fogon_special"):
		event(&"boom", e.pos, 46.0)
		blast(e.pos, 46.0, val(&"fogon_special"), &"blast")
	if has(&"nevada_special"):
		_freeze_foe(e, val(&"nevada_special"))
	if has(&"contrapeso_special"):
		event(&"pull", e.pos, 95.0)
		for o: Foe in enemies:
			var d: float = Geo.dist(o.pos, e.pos)
			if o != e and o.hp > 0 and d < 95.0:
				shove(o, Geo.angle(o.pos, e.pos), minf(420.0, d * 9.0), true)


func _burn(e: Foe, dps: float, t: float) -> void:
	if e.hp <= 0:
		return
	if e.burn_t <= 0.0:
		e.burn_tick = 0.5
	e.burn_dps = maxf(e.burn_dps if e.burn_t > 0.0 else 0.0, dps)
	e.burn_t = maxf(e.burn_t, t)


func chill(e: Foe, t: float) -> void:
	e.chill = maxf(e.chill, t)


func _freeze_foe(e: Foe, t: float) -> void:
	if e.hp <= 0:
		return
	if e.kind == &"boss" or e.armor > 0:
		chill(e, t * 2.0)
		return
	e.frozen = maxf(e.frozen, t)
	chill(e, t + 1.5)
	cancel(e)
	event(&"ice", e.pos, e.radius)


## Ritmo de un rival según el juramento, el frío y la tinta.
func pace(e: Foe) -> float:
	var k: float = 1.0 + vow(&"prisa") / 100.0
	if e.chill > 0.0:
		k *= 0.82 if e.kind == &"boss" else 0.6
	if e.inked > 0.0:
		k *= 0.85 if e.kind == &"boss" else 0.55
	return k


## Con el tiempo detenido, los rivales casi no avanzan; los jefes van a cámara lenta.
func flow(e: Foe) -> float:
	if stasis <= 0.0:
		return 1.0
	return 0.4 if e.boss or e.kind == &"boss" or e.kind == &"rival" else 0.06


func _chain(from: Foe, jumps: int, dmg: float) -> void:
	var seen: Dictionary[Foe, bool] = {from: true}
	var at: Foe = from
	var cold: bool = has(&"superconductor")
	if cold and from.chill > 0.0:
		jumps += 1
	for i: int in jumps:
		var next: Foe = null
		var best: float = 118.0
		for e: Foe in enemies:
			if e.hp > 0 and not seen.has(e):
				var d: float = Geo.dist(at.pos, e.pos)
				if d < best:
					best = d
					next = e
		if not next:
			break
		seen[next] = true
		event(&"chain", at.pos, 0.0, 0, next.pos)
		hit(next, dmg * (2.0 if cold and next.chill > 0.0 else 1.0), &"chain")
		if has(&"plasma"):
			_burn(next, 8.0, 3.0)
		at = next
	# Contra un solo rival (los jefes) el rayo rebota sobre él: nunca es un don muerto.
	if seen.size() == 1 and from.hp > 0:
		event(&"chain", from.pos + Vector2(14.0, -18.0), 0.0, 0, from.pos)
		hit(from, dmg * 0.8, &"chain")
		if has(&"plasma"):
			_burn(from, 8.0, 3.0)


func hit(e: Foe, amount: float, src: StringName = &"attack", heavy: bool = false, id: int = 0) -> void:
	if e.hp <= 0:
		return
	var h: Hero = hero
	var direct: bool = src == &"attack" or src == &"special"
	if direct and (_evades(e) or _blocks(e, amount, heavy or src == &"special")):
		return
	var mul: float = 1.0 + (0.35 if perks.has(&"power") else 0.0) + strength + (0.25 if h.over else 0.0)
	if h.counter > 0.0 and direct:
		mul *= 1.6
		h.counter = 0.0
		event(&"counter", e.pos, e.radius).who = e
		freeze = maxf(freeze, 0.06)
	if e.inked > 0.0:
		mul *= 1.2
	if e.burn_t > 0.0 and src != &"burn":
		mul *= 1.0 + val(&"fogon_passive") / 100.0
	var dmg: int = maxi(1, roundi(amount * (1.0 if src == &"hazard" else mul)))
	var done: int = 0
	if e.armor > 0:
		var a: int = mini(e.armor, dmg)
		e.armor -= a
		dmg -= a
		done += a
		_hit_event(e, a, &"armor")
		if e.armor <= 0:
			event(&"break", e.pos, e.radius)
			e.stun = 0.9
			cancel(e)
			freeze = maxf(freeze, 0.06)
	if dmg > 0:
		dmg = mini(e.hp, dmg)
		e.hp -= dmg
		done += dmg
		_hit_event(e, dmg, src)
	if src != &"hazard" and src != &"burn" and src != &"assist":
		add_flair(StringName("attack" + str(id)) if src == &"attack" else src, minf(6.0, 0.7 + done * 0.045))
	if src != &"ult" and src != &"hazard" and src != &"assist":
		add_charge(done / 8.5 * (1.0 + (0.6 if perks.has(&"charge") else 0.0) + val(&"centella_passive") / 100.0 + rank * 0.04))
	if e.hp <= 0:
		defeat(e)


func _hit_event(e: Foe, n: int, src: StringName) -> void:
	var ev: Sim.Event = event(&"hit", e.pos, e.radius, n)
	ev.src = src
	ev.who = e


## Tu rival a veces esquiva los golpes directos.
func _evades(e: Foe) -> bool:
	if e.kind != &"rival" or e.slip > 0.0 or e.evade > 0.0 or e.stun > 0.0 or is_aiming(e) or not dice.below(0.3):
		return false
	e.evade = 2.6
	e.slip = 0.12
	e.direction = Geo.angle(e.pos, hero.pos) + (1.0 if dice.below(0.5) else -1.0) * 1.9
	e.pose = null
	event(&"evade", e.pos, e.radius)
	return true


## El escudero para los golpes que le llegan de frente hasta que se le rompe la guardia.
func _blocks(e: Foe, amount: float, strong: bool) -> bool:
	if e.kind != &"escudo" or e.guard <= 0.0 or e.open > 0.0 or e.stun > 0.0 or e.frozen > 0.0:
		return false
	if absf(Geo.turn(e.look, Geo.angle(e.pos, hero.pos))) >= 1.25:
		return false
	e.guard -= amount * (2.2 if strong else 1.0)
	event(&"block", e.pos, e.radius).dir = e.look
	if e.guard > 0.0:
		return true
	e.open = 2.6
	e.stun = 1.1
	cancel(e)
	stats.guards += 1
	add_flair(&"guard", 14.0)
	freeze = maxf(freeze, 0.06)
	event(&"guardbreak", e.pos, e.radius)
	return false


func defeat(e: Foe) -> void:
	if e.kind == &"rival":
		_yield(e)
		return
	event(&"death", e.pos, e.radius).who = e
	kills += 1
	stats.kills += 1
	if e.elite:
		stats.elites += 1
	add_flair(&"kill", 6.0)
	if not e.summoned:
		remaining -= 1
	var coins: int = roundi(GameData.catalog.foe(e.kind).coins * (2.0 if e.elite else 1.0) * (1.0 + rank * 0.12))
	if coins and not e.summoned:
		credits += coins
		event(&"coin", e.pos, 0.0, coins)
	if e.kind == &"boss":
		corpse = e
	freeze = maxf(freeze, 0.25 if e.kind == &"boss" else 0.07 if e.elite or e.kind == &"brute" else 0.025)
	if has(&"volcan") and e.burn_t > 0.0:
		event(&"boom", e.pos, 56.0)
		for o: Foe in blast(e.pos, 56.0, 34.0, &"blast"):
			_burn(o, 8.0, 2.0)


## Tu rival no muere: hinca la rodilla y se queda a verte seguir.
func _yield(e: Foe) -> void:
	var coins: int = GameData.catalog.foe(&"rival").coins
	remaining -= 1
	credits += coins
	stats.duel = 1
	freeze = 0.22
	slow = 0.7
	shots = []
	tells = []
	fires = []
	guest = Mate.new(&"rival", e.id, e.pos, e.facing, &"kneel")
	event(&"yield", e.pos, 120.0).who = e
	event(&"coin", e.pos, 0.0, coins)
	bubble(guest, GameData.catalog.hero(e.id).win_line, 3.4)


## Choque contra un muro o una columna.
func slam_into(e: Foe) -> void:
	stats.slams += 1
	add_flair(&"slam", 9.0)
	var dmg: float = 14.0 + val(&"contrapeso_passive") + e.slam
	e.slam = 0.0
	e.knockback = 0.0
	e.stun = maxf(e.stun, 0.4)
	event(&"slam", e.pos, e.radius)
	if has(&"rompehielos") and e.chill > 0.0:
		event(&"shatter", e.pos, 58.0)
		blast(e.pos, 58.0, dmg * 3.0, &"slam")
		e.chill = 0.0
		e.frozen = 0.0
	else:
		hit(e, dmg, &"slam")


func hurt(amount: float) -> void:
	var h: Hero = hero
	if stage == &"exit":
		return
	if h.invuln > 0.0:   # esquiva perfecta: atravesar un ataque en plena esquiva
		if h.since_dash < 0.2 and not h.dodged and stage == &"fight":
			h.dodged = true
			h.counter = 1.4
			slow = maxf(slow, 0.42)
			stats.dodges += 1
			add_charge(9.0)
			h.limit = minf(100.0, h.limit + 14.0)
			add_flair(&"dodge", 16.0)
			event(&"dodge", h.pos, 40.0)
		return
	var n: int = maxi(1, roundi(amount * foe_damage * (1.0 - val(&"nevada_passive") / 100.0) * GameData.catalog.style(style).damage_taken * (1.0 - support)))
	room_hurt = true
	flair *= 0.55
	_rerank()
	h.hp = maxi(0, h.hp - n)
	h.invuln = 0.62
	h.hurt_time = 0.09
	freeze = maxf(freeze, 0.05)
	event(&"hurt", h.pos, 10.0, n)


# ---------- proyectiles, fuego y escenario ----------

## `hits` 0 significa que atraviesa a todos.
func bullet(kind: StringName, at: Vector2, dir: float, speed: float, r: float, damage: float, hits: int = 1) -> void:
	var s := Sim.Shot.new()
	s.kind = kind
	s.pos = at
	s.vel = Vector2(cos(dir) * speed, sin(dir) * speed * Geo.FLAT)
	s.r = r
	s.damage = damage
	s.hits = hits
	s.pierce = hits == 0
	shots.append(s)


## Borra los disparos rivales; con un radio, solo los que están dentro.
func _drop_enemy_shots(at: Vector2 = Vector2.ZERO, r: float = INF) -> void:
	var kept: Array[Sim.Shot] = []
	for s: Sim.Shot in shots:
		if s.kind != &"enemy" or Geo.dist(s.pos, at) > r:
			kept.append(s)
	shots = kept


func _update_shots(dt: float) -> void:
	var live: Array[Sim.Shot] = []
	var all: Array[Sim.Shot] = shots
	shots = []
	for s: Sim.Shot in all:
		if _move_shot(s, dt * 0.08 if s.kind == &"enemy" and stasis > 0.0 else dt):
			live.append(s)
	live.append_array(shots)
	shots = live


func _move_shot(s: Sim.Shot, dt: float) -> bool:
	s.pos += s.vel * dt
	for p: Sim.Prop in props:
		if Geo.dist(s.pos, p.pos) >= p.r + minf(5.0, s.r):
			continue
		if p.kind == &"barrel":
			if s.kind != &"enemy":
				light(p)
			if not s.pierce:
				return false
		elif s.kind != &"special":
			event(&"spark", s.pos, 5.0)
			return false
	if s.kind == &"enemy":
		if Geo.dist(s.pos, hero.pos) < s.r + 8.0:
			hurt(s.damage)
			return hero.dashing > 0.0
	elif not _shot_hits(s):
		return false
	return s.pos.x > 15.0 and s.pos.x < 625.0 and s.pos.y > 65.0 and s.pos.y < 328.0


func _shot_hits(s: Sim.Shot) -> bool:
	for e: Foe in enemies.duplicate():
		if e.hp <= 0 or s.touched.has(e) or Geo.dist(s.pos, e.pos) > s.r + e.radius:
			continue
		s.touched[e] = true
		var dir: float = atan2(s.vel.y / Geo.FLAT, s.vel.x)
		if s.kind == &"special":
			hit(e, s.damage, &"special")
			_stop_once(&"special", SPECIAL_STOP)
			_on_special(e)
			shove(e, dir, 120.0, false)
		else:
			hit(e, s.damage, &"attack")
			_on_attack(e)
			if has(&"contrapeso_attack"):
				shove(e, dir, 150.0, false)
		if not s.pierce:
			s.hits -= 1
			if s.hits <= 0:
				return false
	return true


func _update_fires(dt: float) -> void:
	var kept: Array[Sim.Fire] = []
	for z: Sim.Fire in fires:
		z.t -= dt
		z.tick -= dt
		if z.tick <= 0.0:
			z.tick += 0.4
			for e: Foe in enemies:
				if e.hp > 0 and Geo.dist(z.pos, e.pos) < z.r + e.radius * 0.6 and e.zone_tick <= time:
					e.zone_tick = time + 0.35
					hit(e, z.dps * 0.4, &"burn")
					_burn(e, z.dps * 0.4, 1.0)
		if z.t > 0.0:
			kept.append(z)
	fires = kept


func light(p: Sim.Prop) -> void:
	if p.fuse == 0.0:
		p.fuse = 0.38


func _update_props(dt: float) -> void:
	for p: Sim.Prop in props.duplicate():
		if p.fuse == 0.0:
			continue
		p.fuse -= dt
		if p.fuse > 0.0:
			continue
		props.erase(p)
		event(&"boom", p.pos, 64.0)
		stats.barrels += 1
		add_flair(&"barrel", 10.0)
		for e: Foe in blast(p.pos, 64.0, 55.0, &"blast"):
			shove(e, Geo.angle(p.pos, e.pos), 300.0, true)
		for q: Sim.Prop in props:
			if q.kind == &"barrel" and Geo.dist(p.pos, q.pos) < 70.0:
				light(q)
		if Geo.dist(p.pos, hero.pos) < 58.0:
			hurt(12)


## Saca a un personaje de las columnas y barriles. Devuelve si chocó.
func collide(o: Actor, in_dash: bool = false) -> bool:
	var bumped: bool = false
	for p: Sim.Prop in props:
		if in_dash and p.kind == &"barrel":
			continue
		var gap: float = p.r + o.radius * 0.7 - Geo.dist(p.pos, o.pos)
		if gap <= 0.0:
			continue
		var out: float = Geo.angle(p.pos, o.pos)
		o.pos = Geo.point(o.pos, out, gap)
		bumped = true
		if o != hero:   # los rivales bordean el obstáculo hacia el héroe
			var side: float = -1.0 if sin(Geo.angle(o.pos, hero.pos) - out) < 0.0 else 1.0
			o.pos = Geo.point(o.pos, out + side * PI / 2.0, gap * 0.9 + 0.4)
	return bumped


## Avanza desde un punto hasta el borde o la primera columna.
func ray(from: Vector2, dir: float) -> Vector2:
	var at: Vector2 = from
	for d: int in range(0, 620, 8):
		var n: Vector2 = Geo.point(from, dir, d + 8.0)
		if n.x < 22.0 or n.x > 618.0 or n.y < 82.0 or n.y > 318.0:
			break
		if props.any(func(p: Sim.Prop) -> bool: return p.kind == &"pillar" and Geo.dist(p.pos, n) < p.r):
			break
		at = n
	return at


# ---------- ataques enemigos ----------

func warn(kind: StringName, owner: Foe, at: Vector2, r: float, duration: float, resolve: Callable, to: Vector2) -> void:
	var t := Sim.Tell.new()
	t.kind = kind
	t.owner = owner
	t.pos = at
	t.to = to
	t.r = r
	t.duration = duration
	t.resolve = resolve
	tells.append(t)


## Golpe en el suelo: avisa, estalla y puede soltar una corona de `ring` balas.
func strike(e: Foe, at: Vector2, r: float, t: float, dmg: int, ring: int = 0, then := Callable()) -> void:
	warn(&"strike", e, at, r, t, func() -> void:
		e.attack = 1.0
		if then.is_valid():
			then.call()
		event(&"strike", at, r)
		if Geo.dist(hero.pos, at) < r:
			hurt(dmg)
		for i: int in ring:
			bullet(&"enemy", at, Geo.angle(e.pos, hero.pos) + TAU * i / ring, 115.0, 5.0, 12.0), at)


func volley(e: Foe, n: int, spread: float, speed: float) -> void:
	var aim: float = Geo.angle(e.pos, hero.pos)
	var titan: bool = e.kind == &"boss"
	var t: float = 0.53 if titan else 0.65
	e.wait = t + (0.62 if titan else 1.35)
	for i: int in n:
		var a: float = aim + spread * (i - (n - 1) / 2.0)
		var to: Vector2 = Geo.point(e.pos, a, Geo.dist(e.pos, hero.pos) + 30.0)
		warn(&"line", e, e.pos, 5.0, t, func() -> void:
			if i == 0:
				event(&"shoot", e.pos, 5.0, 0, to)
			e.attack = 1.0
			bullet(&"enemy", e.pos, a, speed, 5.0, 12.0 if titan else 10.0), to)
