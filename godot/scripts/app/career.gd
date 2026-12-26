class_name Career
extends RefCounted
## La carrera de héroe: qué se gana al terminar una partida, misiones y compras.

class Result:
	var id: StringName
	var count: int
	var done: bool


## Resumen de una partida terminada, para la pantalla final.
class Summary:
	var won: bool
	var quit: bool
	var hero: String
	var rival: String
	var oath: int                    ## Puntos del juramento.
	var rescued: int
	var duel: int
	var room: int
	var kills: int
	var time: float
	var cores: int
	var fans: int
	var place_before: int
	var place_after: int
	var new_license: String = ""
	var opened_oath: bool = false    ## Primera victoria: se desbloquea el juramento.
	var record_cores: int = 0        ## Premio por superar tu récord de juramento.
	var support: int = 0             ## Resistencia del Modo Apoyo, en %, si creció.
	var missions: Array[Result] = []

const SLOTS: int = 3
const FIRST_MISSIONS: Array[StringName] = [&"civil", &"control", &"duelo"]


static func deal_missions(p: Progress) -> void:
	while p.missions.size() < SLOTS:
		var taken: Array[StringName] = []
		for m: Progress.Mission in p.missions:
			taken.append(m.id)
		for id: String in p.recent_missions:
			taken.append(StringName(id))
		var free: Array[StringName] = []
		for m: MissionData in GameData.catalog.missions:
			if not taken.has(m.id):
				free.append(m.id)
		if p.missions_done == 0:
			for id: StringName in FIRST_MISSIONS:
				if not taken.has(id):
					free = [id]
					break
		p.missions.append(Progress.Mission.new(free.pick_random()))


## Cierra una partida: reparte núcleos, seguidores, misiones y desbloqueos.
static func finish(p: Progress, run: Run, quit: bool) -> Summary:
	var catalog: Catalog = GameData.catalog
	var out := Summary.new()
	var stats: Sim.Stats = run.stats
	out.won = run.phase == &"won"
	out.quit = quit
	out.hero = catalog.hero(run.hero_id).title
	out.rival = catalog.hero(run.rival_id).title
	out.oath = Oath.points(run.oath)
	out.rescued = stats.rescued
	out.duel = stats.duel
	out.room = run.room
	out.kills = run.kills
	out.time = run.time
	out.cores = roundi(run.cores_won * (1.0 + out.oath * Oath.CORES_PER_POINT))
	out.fans = roundi((run.room * 2 + stats.rescued * 4 + stats.top_rank * 2 + stats.duel * 15 + (40 if out.won else 0)) * (1.0 + out.oath * Oath.FANS_PER_POINT))
	out.place_before = GameData.position_of(p.fans)
	var license: int = GameData.license_level(p.fans)
	p.fans += out.fans
	out.place_after = GameData.position_of(p.fans)
	if GameData.license_level(p.fans) > license:
		out.new_license = GameData.license_of(p.fans)
	deal_missions(p)
	_score_missions(p, stats, out)
	p.cores += out.cores
	p.runs += 1
	p.best = maxi(p.best, run.room)
	p.met = PackedStringArray(run.met.keys())
	p.prisma_unlocked = p.prisma_unlocked or stats.duel > 0
	p.run = {}
	if out.won:
		out.opened_oath = p.wins == 0
		p.wins += 1
		if out.oath > p.oath_record:
			out.record_cores = (out.oath - p.oath_record) * Oath.RECORD_CORES
			p.oath_record = out.oath
			p.cores += out.record_cores
	elif not quit and p.options.support:
		var before: float = p.support_power()
		p.support_falls += 1
		if p.support_power() > before:
			out.support = roundi(p.support_power() * 100.0)
	return out


static func _score_missions(p: Progress, stats: Sim.Stats, out: Summary) -> void:
	var left: Array[Progress.Mission] = []
	for m: Progress.Mission in p.missions:
		var data: MissionData = GameData.catalog.mission(m.id)
		m.count += int(stats.get(data.stat))
		var result := Result.new()
		result.id = m.id
		result.count = m.count
		result.done = m.count >= data.goal
		out.missions.append(result)
		if not result.done:
			left.append(m)
			continue
		p.cores += data.cores
		p.missions_done += 1
		p.recent_missions.insert(0, String(m.id))
	p.recent_missions = p.recent_missions.slice(0, 5)
	p.missions = left
	deal_missions(p)


## Precio del siguiente nivel de una mejora, o -1 si ya está al máximo.
static func price_of(p: Progress, u: UpgradeData) -> int:
	var level: int = p.level_of(u.id)
	return u.costs[level] if level < u.costs.size() else -1


static func buy(p: Progress, u: UpgradeData) -> bool:
	var price: int = price_of(p, u)
	if price < 0 or p.cores < price:
		return false
	p.cores -= price
	p.levels[String(u.id)] = p.level_of(u.id) + 1
	return true


## Precio del siguiente rango de una técnica, o -1 si ya está al máximo.
static func technique_price(p: Progress, t: TechniqueData) -> int:
	var rank: int = p.technique_rank(t.id)
	return t.costs[rank] if rank < t.max_rank() else -1


## Consigue o mejora una técnica. La primera vez, además, te la pone.
static func train(p: Progress, t: TechniqueData) -> bool:
	var price: int = technique_price(p, t)
	if price < 0 or p.cores < price:
		return false
	p.cores -= price
	p.techniques[String(t.id)] = p.technique_rank(t.id) + 1
	p.technique_of[String(t.style)] = String(t.id)
	return true


static func is_style_open(p: Progress, style: StringName) -> bool:
	return style != &"prisma" or p.prisma_unlocked


## El Juramento de Héroe se abre al vencer al Titán por primera vez.
static func is_oath_open(p: Progress) -> bool:
	return p.wins > 0


## Los amuletos de los mentores llegan al conocerlos; los demás, con la licencia o el Festival.
static func is_charm_open(p: Progress, c: CharmData) -> bool:
	if c.mentor and not p.met.has(String(c.mentor)):
		return false
	return p.fans >= c.fans and (p.prisma_unlocked or not c.needs_duel)


## Titular y entradilla del periódico. Devuelve [titular, texto].
static func headline(s: Summary) -> PackedStringArray:
	if s.won:
		if s.oath >= 8:
			return ["%s cumple su juramento" % s.hero, "Los expertos creían que era imposible vencer al Titán con %d puntos de peligro." % s.oath]
		return ["¡%s derriba al Titán!" % s.hero, "La ciudad respira. %s asegura que «solo le echó una mano»." % s.rival]
	if s.quit:
		return ["%s se retira a descansar" % s.hero, "La Academia Cénit confirma que está bien y que volverá pronto."]
	if s.room >= 11:
		return ["El Titán resiste… por ahora", "%s llegó hasta la cima y se quedó a un paso." % s.hero]
	if s.rescued >= 3:
		return ["Vecinos a salvo gracias a %s" % s.hero, "Rescató a %d personas antes de caer en la sala %d." % [s.rescued, s.room]]
	if s.duel > 0:
		return ["%s conquista el Festival" % s.hero, "Venció a %s, pero La Marea pudo con su patrulla en la sala %d." % [s.rival, s.room]]
	if s.room >= 6:
		return ["La Marea golpea el Distrito Neón", "%s aguantó hasta la sala %d. «Volveré», promete." % [s.hero, s.room]]
	return ["Primeros pasos de %s" % s.hero, "Su patrulla terminó en la sala %d. Sus mentores ven talento." % s.room]
