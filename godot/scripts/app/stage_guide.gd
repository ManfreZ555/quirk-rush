class_name StageGuide
extends RefCounted
## Decide qué se anuncia al empezar cada sala. No toca la interfaz: devuelve el aviso.

class Notice:
	var title: String
	var text: String
	var tone := Color("17ffda")
	var seconds: float = 1.3
	var big: bool = false       ## Rótulo de cine en vez de aviso.
	var duel: bool = false      ## Cara a cara del Festival.

	func _init(p_title: String, p_text: String, p_seconds: float, p_tone: Color = Color("17ffda"), p_big: bool = false) -> void:
		title = p_title
		text = p_text
		seconds = p_seconds
		tone = p_tone
		big = p_big

const TIPS: Dictionary[int, String] = {2: "limit", 3: "dodge", 4: "ally"}

var _last: String = ""


func reset(run: Run) -> void:
	_last = "%d%s" % [run.room, run.stage]


## Aviso para el momento actual, o null si no toca ninguno.
func next(run: Run, progress: Progress, input: PlayerInput) -> Notice:
	var key: String = "%d%s" % [run.room, run.stage]
	if key == _last:
		return null
	_last = key
	match run.stage:
		&"fight": return _fight(run, progress, input)
		&"loot": return _loot(run, progress)
		&"doors":
			if run.doors.any(func(d: Sim.Door) -> bool: return d.reward.type == &"deal") and not progress.tips_seen.has("deal"):
				progress.tips_seen.append("deal")
				return Notice.new("Una puerta de Trueque", "Aceptas una desventaja unas salas y después ganas algo mejor", 4.0, GameData.catalog.dealer.color)
			if run.room < 3:
				return Notice.new("Elige una puerta", "El icono es lo que ganarás en la próxima sala", 2.4)
	return null


func _fight(run: Run, progress: Progress, input: PlayerInput) -> Notice:
	match run.type:
		&"duel":
			var rival: HeroData = GameData.catalog.hero(run.rival_id)
			var n := Notice.new(rival.title.to_upper(), "Combate del Festival de Héroes", 2.3, rival.color, true)
			n.duel = true
			return n
		&"boss": return Notice.new("TITÁN", "El coloso de la cima", 2.3, Palette.RED, true)
		&"elite": return Notice.new(run.boss_name.to_upper(), "Rompe su armadura dorada para poder empujarlos", 2.5, Color("ffcf4a"), true)
	if run.rescue:
		return Notice.new("¡RESCATE!", "Quédate junto a los civiles hasta liberarlos", 2.3, Color("7dffb0"), true)
	if run.hard:
		return Notice.new("Sala de élite", "Rivales con armadura, mejor botín", 1.5, Color("ffcf4a"))
	if run.room == 6:
		return Notice.new(GameData.ZONE_NAMES[1].to_upper(), "Territorio de La Marea", 2.0, Color("ff5fd2"), true)
	return _tip(run, progress, input)


## Consejos que salen una sola vez.
func _tip(run: Run, progress: Progress, input: PlayerInput) -> Notice:
	var id: String = TIPS.get(run.room, "")
	if id.is_empty() or progress.tips_seen.has(id):
		return null
	progress.tips_seen.append(id)
	match id:
		"limit": return Notice.new("Prueba tu Límite", "Pulsa %s: más fuerza y velocidad. Suéltalo en la zona dorada" % input.name_of(&"over"), 4.5, Color("7dffe0"))
		"dodge": return Notice.new("Esquiva perfecta", "Atraviesa un ataque al esquivar y tu próximo golpe será crítico", 4.5, Color("8fdcff"))
	var ally: AllyData = GameData.catalog.ally(run.ally)
	return Notice.new("Pide refuerzos", "Pulsa %s y %s peleará a tu lado" % [input.name_of(&"ally"), ally.title], 4.5, ally.color)


func _loot(run: Run, progress: Progress) -> Notice:
	match run.type:
		&"duel":
			var gold := Color("ffd034")
			if run.stats.duel == 0:
				return Notice.new("Combate perdido", "Tu rival te deja seguir. Recupera el aliento", 3.0, gold)
			if progress.prisma_unlocked:
				return Notice.new("¡Ganaste el combate!", "El público corea tu nombre", 3.0, gold)
			progress.prisma_unlocked = true
			Save.store()
			return Notice.new("¡Prisma desbloqueada!", "Elígela en la base para jugar con ella", 3.0, gold)
		&"shop": return Notice.new("Don Chatarra", "Acércate al mostrador", 1.6, Color("6fe3ff"))
	return Notice.new("Sala despejada", "Camina hasta la recompensa" if run.room == 1 else "", 1.3)
