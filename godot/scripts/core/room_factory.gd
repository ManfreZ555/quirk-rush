class_name RoomFactory
extends RefCounted
## Prepara salas, oleadas, puertas y ofertas. Usa el azar de la partida.

const SPAWNS: PackedVector2Array = [Vector2(166, 110), Vector2(564, 223), Vector2(165, 283), Vector2(475, 107), Vector2(72, 184), Vector2(477, 282), Vector2(320, 103), Vector2(321, 292)]
## Posición de las puertas según cuántas haya.
const DOOR_X: Array[Array] = [[], [320.0], [162.0, 478.0], [162.0, 320.0, 478.0]]
const PILLARS: Array[Array] = [
	[],
	[Vector2(200, 172), Vector2(440, 226)],
	[Vector2(176, 200), Vector2(464, 200)],
	[Vector2(320, 158), Vector2(226, 252), Vector2(414, 252)],
	[Vector2(214, 150), Vector2(426, 150), Vector2(214, 250), Vector2(426, 250)],
]
const BARRELS: Array[Vector2] = [Vector2(120, 146), Vector2(520, 146), Vector2(120, 252), Vector2(520, 252), Vector2(320, 116), Vector2(255, 200), Vector2(385, 200)]
const CIVIL_SPOTS: Array[Vector2] = [Vector2(96, 184), Vector2(544, 184), Vector2(150, 270), Vector2(490, 270), Vector2(320, 128), Vector2(210, 122), Vector2(430, 122)]
const MINIBOSS_NAMES: PackedStringArray = ["MARTILLOS GEMELOS", "OJOS DEL DISTRITO"]
const DEAL_ROOMS: Array[int] = [3, 6]       ## Salas que puede guardar Trueque: más tarde no daría tiempo a cobrar.
const DEAL_LENGTH: Array[int] = [2, 3, 3]   ## Combates que dura la desventaja, según la rareza.
const GOODS: Array[Dictionary] = [
	{"id": &"med", "title": "Botiquín", "icon": &"heart", "cost": 40, "text": "Recupera 40 de vida."},
	{"id": &"boon", "title": "Contacto", "icon": &"bolt", "cost": 85, "text": "Un mentor al azar te ofrece un don, con más opciones de que sea raro."},
	{"id": &"module", "title": "Módulo", "icon": &"gear", "cost": 105, "text": "Elige uno entre tres módulos del taller."},
	{"id": &"maxhp", "title": "Refuerzo", "icon": &"power", "cost": 70, "text": "+20 de vida máxima."},
]


static func fill(run: Run) -> void:
	match run.type:
		&"fight":
			_fill_fight(run)
		&"elite":
			var mini: int = run.dice.pick([0, 1])
			run.boss_name = MINIBOSS_NAMES[mini]
			run.packs = _miniboss(mini)
			for at: Vector2 in [Vector2(130, 146), Vector2(510, 252)]:
				run.props.append(Sim.Prop.new(&"barrel", at, 10.0))
		&"duel":
			run.boss_name = GameData.catalog.hero(run.rival_id).title.to_upper()
			run.packs = [[Sim.Spec.new(&"rival", false, true)]]
		&"boss":
			run.boss_name = "TITÁN"
			run.packs = [[Sim.Spec.new(&"boss", false, true)]]
	for pack: Array in run.packs:
		run.total += pack.size()
	run.remaining = run.total


static func _fill_fight(run: Run) -> void:
	run.packs = _build_packs(run)
	if run.room > 1:
		var pillars := PackedVector2Array(run.dice.pick(PILLARS) as Array)
		for at: Vector2 in pillars:
			run.props.append(Sim.Prop.new(&"pillar", at, 15.0))
		var free: Array[Vector2] = []
		for at: Vector2 in run.dice.shuffled(BARRELS):
			if _clear_of(at, pillars, 48.0):
				free.append(at)
		for at: Vector2 in free.slice(0, 1 + int(run.dice.roll() * 3)):
			run.props.append(Sim.Prop.new(&"barrel", at, 10.0))
	if run.rescue:
		run.rescue_seen += 1
		run.rescue_time = 48.0
		run.packs = run.packs.slice(0, 2)
		var props := PackedVector2Array()
		for p: Sim.Prop in run.props:
			props.append(p.pos)
		for at: Vector2 in run.dice.shuffled(CIVIL_SPOTS):
			if run.civils.size() < 3 and _clear_of(at, props, 44.0):
				var civil := Sim.Civil.new()
				civil.pos = at
				civil.look = (run.civils.size() + run.room) % 4
				civil.facing = 1 if at.x < 320.0 else -1
				run.civils.append(civil)
	elif run.room >= 6 and run.dice.below(0.45):
		run.hazard = 3.0


static func _clear_of(at: Vector2, others: PackedVector2Array, gap: float) -> bool:
	for other: Vector2 in others:
		if Geo.dist(at, other) <= gap:
			return false
	return true


static func _build_packs(run: Run) -> Array[Array]:
	var room: int = run.room
	var pool: Array[StringName] = [&"drone"]
	match room:
		1: pass
		2: pool = [&"drone", &"drone", &"gunner"]
		3: pool = [&"drone", &"gunner", &"bomb", &"brute"]
		4, 5: pool = [&"drone", &"gunner", &"bomb", &"laser", &"brute"]
		_: pool = [&"drone", &"gunner", &"bomb", &"laser", &"brute", &"sombra", &"sombra", &"escudo", &"escudo"]
	var cap: Dictionary[StringName, int] = {&"drone": 5, &"gunner": 3, &"bomb": 3, &"laser": 2, &"brute": 2 if room > 6 else 1, &"sombra": 2, &"escudo": 2 if room > 7 else 1}
	var packs: Array[Array] = []
	for n: int in (2 if room < 3 else 3 if room < 7 else 4):
		var crowd: float = (1.0 + run.vow(&"horda") / 100.0) * (1.0 + run.price(&"tumulto") / 100.0)
		var left: float = (3.0 + room * 0.6) * (1.1 if run.hard else 1.0) * crowd
		var pack: Array[Sim.Spec] = []
		var count: Dictionary[StringName, int] = {}
		while pack.size() < (SPAWNS.size() if crowd > 1.0 else 7):
			var fits: Array[StringName] = []
			for kind: StringName in pool:
				if GameData.catalog.foe(kind).cost <= left + 0.25 and count.get(kind, 0) < cap[kind]:
					fits.append(kind)
			if fits.is_empty():
				break
			var chosen: StringName = run.dice.pick(fits)
			count[chosen] = count.get(chosen, 0) + 1
			left -= GameData.catalog.foe(chosen).cost
			pack.append(Sim.Spec.new(chosen))
		if run.hard:   # el más caro lleva armadura y sale primero
			_sort_by_cost(pack)
			pack[0].elite = true
		packs.append(pack)
	return packs


static func _sort_by_cost(pack: Array[Sim.Spec]) -> void:
	for i: int in range(1, pack.size()):   # inserción: conserva el orden de los empates
		var spec: Sim.Spec = pack[i]
		var j: int = i - 1
		while j >= 0 and GameData.catalog.foe(pack[j].kind).cost < GameData.catalog.foe(spec.kind).cost:
			pack[j + 1] = pack[j]
			j -= 1
		pack[j + 1] = spec


static func _miniboss(which: int) -> Array[Array]:
	if which == 0:
		return [[Sim.Spec.new(&"brute", true, true), Sim.Spec.new(&"brute", true, true)], [Sim.Spec.new(&"drone"), Sim.Spec.new(&"bomb"), Sim.Spec.new(&"bomb")]]
	return [[Sim.Spec.new(&"laser", true, true), Sim.Spec.new(&"laser", true, true), Sim.Spec.new(&"bomb"), Sim.Spec.new(&"bomb")], [Sim.Spec.new(&"drone"), Sim.Spec.new(&"drone"), Sim.Spec.new(&"gunner")]]


## Puntos de aparición para una oleada; los que tocan al héroe quedan al final.
static func spawn_spots(run: Run) -> PackedVector2Array:
	var shift: int = (2 * run.pack + run.room) % SPAWNS.size()
	var far := PackedVector2Array()
	var near := PackedVector2Array()
	for i: int in SPAWNS.size():
		var at: Vector2 = SPAWNS[(i + shift) % SPAWNS.size()]
		if Geo.dist(at, run.hero.pos) < 104.0:
			near.append(at)
		else:
			far.append(at)
	far.append_array(near)
	return far


static func doors(run: Run) -> Array[Sim.Door]:
	var dice: Dice = run.dice
	var type: StringName = GameData.ROUTE[run.room]
	var deck: Array[Sim.Door] = []
	if type == &"boss" or type == &"shop" or type == &"duel":
		deck.append(Sim.Door.new(type, Sim.Reward.new(type)))
	else:
		var ids: Array[StringName] = []
		for m: MentorData in GameData.catalog.mentors:
			ids.append(m.id)
		var mentors: Array = dice.shuffled(ids)
		if type == &"elite":
			for m: StringName in mentors.slice(0, 2):
				deck.append(Sim.Door.new(type, Sim.Reward.new(&"boon", m), true))
		else:
			_fight_doors(run, type, mentors, deck)
	for i: int in deck.size():
		var x: float = DOOR_X[deck.size()][i]
		deck[i].pos = Vector2(x, 92.0)
	return deck


static func _fight_doors(run: Run, type: StringName, mentors: Array, deck: Array[Sim.Door]) -> void:
	var dice: Dice = run.dice
	var pool: Array[StringName] = [&"module", &"module", &"heart"]
	if run.boons.size() > 1:
		pool.append(&"training")
	pool.append_array([&"credits", &"cores"] as Array[StringName])
	var others: Array[StringName] = []
	for t: StringName in dice.shuffled(pool):
		if not others.has(t):
			others.append(t)
	var three: bool = dice.below(0.6)
	var list: Array[Sim.Reward] = [Sim.Reward.new(&"boon", mentors[0])]
	list.append(Sim.Reward.new(&"boon", mentors[1]) if dice.below(0.55) else Sim.Reward.new(others.pop_back()))
	if three:
		list.append(Sim.Reward.new(others.pop_back()))
	if DEAL_ROOMS.has(run.room + 1) and dice.below(0.45 if run.deal_seen or run.room < DEAL_ROOMS.back() - 1 else 0.85):
		run.deal_seen = true
		list.resize(mini(2, list.size()))
		list.append(Sim.Reward.new(&"deal"))
	for reward: Sim.Reward in dice.shuffled(list):
		deck.append(Sim.Door.new(type, reward))
	var rescue: Sim.Door = null
	if (run.rescue_seen == 0 and run.room >= 2) or dice.below(0.3):
		rescue = dice.pick(deck)
		rescue.rescue = true
	if run.room > 1 and dice.below(0.5):
		var tough: Sim.Door = dice.pick(deck)
		if tough != rescue:
			tough.hard = true


# ---------- ofertas ----------

static func roll_tier(run: Run, bonus: float) -> int:
	var x: float = run.dice.roll()
	var epic: float = 0.05 + run.luck * 0.04 + bonus * 0.12
	var rare: float = 0.22 + run.luck * 0.09 + bonus * 0.3 + run.gift(&"fortuna") / 100.0
	return 2 if x < epic else 1 if x < epic + rare else 0


static func boon_offer(run: Run, mentor: StringName, bonus: float) -> Sim.Offer:
	var dice: Dice = run.dice
	var m: MentorData = GameData.catalog.mentor(mentor)
	var pool: Array[BoonData] = []
	for b: BoonData in GameData.catalog.boons:
		if b.mentors[0] == mentor and not run.boons.has(b.id):
			pool.append(b)
	# Primero los huecos libres: reemplazar un don es una opción, no lo normal.
	var free: Array[BoonData] = []
	var taken: Array[BoonData] = []
	for b: BoonData in dice.shuffled(pool):
		if run.slot_owner(b.slot, b.id):
			taken.append(b)
		else:
			free.append(b)
	free.append_array(taken)
	var called: bool = mentor == run.charm_mentor() and not run.charm_used   # el amuleto asegura rareza la primera vez
	run.charm_used = run.charm_used or called
	var offer := Sim.Offer.new(&"boon")
	offer.mentor = mentor
	for b: BoonData in dice.shuffled(free.slice(0, 3)):
		var c := Sim.Choice.new()
		c.boon = b
		c.tier = maxi(roll_tier(run, bonus), 1 if called else 0)
		offer.choices.append(c)
	var duo: BoonData = _duo_for(run, mentor)
	if duo and dice.below(0.55):
		var c := Sim.Choice.new()
		c.boon = duo
		c.tier = 3
		if offer.choices.size() > 2:
			offer.choices[2] = c
		else:
			offer.choices.append(c)
	if offer.choices.is_empty():
		return training_offer(run)
	offer.line = _greeting(run, m, run.room == 1 and dice.below(0.6))
	return offer


## Lo que dice quien te atiende. Con `back`, recuerda que ya volviste de otra patrulla.
static func _greeting(run: Run, m: MentorData, back: bool) -> String:
	var known: bool = run.met.has(m.id)
	run.met[m.id] = true
	if not known:
		return m.first_line
	if run.hero.hp < run.hero.max_hp * 0.3:
		return m.low_line
	return m.back_line if back else str(run.dice.pick(m.lines))


## Tres tratos: cada uno junta una desventaja pasajera y un premio para el resto de la partida.
static func deal_offer(run: Run, bonus: float) -> Sim.Offer:
	var dice: Dice = run.dice
	var catalog: Catalog = GameData.catalog
	var gifts: Array = dice.shuffled(catalog.gifts)
	var prices: Array = dice.shuffled(catalog.prices.filter(func(c: ClauseData) -> bool: return run.price(c.id) == 0))
	var offer := Sim.Offer.new(&"deal")
	offer.mentor = catalog.dealer.id
	for i: int in 3:
		var c := Sim.Choice.new()
		c.tier = roll_tier(run, bonus)
		var prize: ClauseData = gifts.filter(func(g: ClauseData) -> bool: return g.value(c.tier) > 0)[0]
		gifts.erase(prize)
		c.deal = Sim.Deal.new(prices[i], prize, c.tier, DEAL_LENGTH[c.tier])
		offer.choices.append(c)
	offer.line = _greeting(run, catalog.dealer, dice.below(0.25) and not run.deals)
	return offer


static func _duo_for(run: Run, mentor: StringName) -> BoonData:
	var ready: Array[BoonData] = GameData.catalog.duos.filter(func(d: BoonData) -> bool:
		return d.mentors.has(mentor) and not run.boons.has(d.id) and run.mentor_owned(d.mentors[0]) and run.mentor_owned(d.mentors[1]))
	return run.dice.pick(ready) if ready else null


## Tres módulos. Si quedan de los exclusivos de tu estilo, siempre sale alguno.
static func module_offer(run: Run) -> Sim.Offer:
	var list: Array[ModuleData] = []
	for m: ModuleData in GameData.catalog.modules:
		if not run.perks.has(m.id) and (m.style == &"" or m.style == run.style):
			list.append(m)
	var picks: Array = run.dice.shuffled(list)
	var own: Array = picks.filter(func(m: ModuleData) -> bool: return m.style != &"")
	picks = picks.slice(0, 3)
	if own and not picks.any(func(m: ModuleData) -> bool: return m.style != &""):
		picks[2] = own[0]
	var offer := Sim.Offer.new(&"module")
	for m: ModuleData in picks:
		var c := Sim.Choice.new()
		c.module = m
		offer.choices.append(c)
	return offer


static func training_offer(run: Run) -> Sim.Offer:
	var list: Array[StringName] = []
	for id: StringName in run.boons:
		if run.boons[id] < 3 and GameData.catalog.boon(id).base > 0.0:
			list.append(id)
	if list.is_empty():
		return module_offer(run)
	var offer := Sim.Offer.new(&"training")
	for id: StringName in run.dice.shuffled(list).slice(0, 3):
		var c := Sim.Choice.new()
		c.boon = GameData.catalog.boon(id)
		c.from_tier = run.boons[id]
		c.tier = c.from_tier + 1
		offer.choices.append(c)
	return offer


static func shop_offer(run: Run) -> Sim.Offer:
	var offer := Sim.Offer.new(&"shop")
	var picks: Array = [GOODS[0]]
	picks.append_array(run.dice.shuffled(GOODS.slice(1)).slice(0, 2))
	for goods: Dictionary in picks:
		var c := Sim.Choice.new()
		c.id = goods["id"]
		c.title = goods["title"]
		c.icon = goods["icon"]
		c.cost = roundi(int(goods["cost"]) * (1.0 + run.vow(&"precios") / 100.0))
		c.text = goods["text"]
		offer.choices.append(c)
	return offer
