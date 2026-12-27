extends SceneTree
## Comprobaciones rápidas de reglas, progreso y guardado, sin gráficos.
##   godot --path godot --headless -s tests/rules.gd

const TICK: float = 1.0 / 120.0

var checks: int = 0
var failures: int = 0


func _initialize() -> void:
	_run_all.call_deferred()


func _run_all() -> void:
	for test: Callable in [
		_catalog_is_complete, _same_seed_same_game, _snapshot_resumes, _broken_snapshot_is_refused, _boon_replaces_slot, _shop_charges_once, _doors_open, _dash_is_invulnerable, _limit_burns_out,
		_early_attack_is_kept, _releasing_attack_stops, _strong_hits_freeze_once, _oath_changes_rules, _overtime_hurts, _charms_work, _techniques_change_attacks, _technique_modules_add_up, _own_modules_show_up, _duos_react, _deals_cost_then_pay, _deals_survive_saving, _support_softens_hits, _old_threat_becomes_oath,
		_progress_round_trip, _progress_ignores_garbage, _upgrades_cost_cores, _techniques_cost_cores, _winning_pays, _oath_pays_more, _missions_refill, _save_survives_corruption,
	]:
		var before: int = failures
		test.call()
		print("%s  %s" % ["bien" if failures == before else "MAL ", test.get_method().trim_prefix("_").replace("_", " ")])
	print("%d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("Falla: " + what)


func _new_run(number: int = 7, style: StringName = &"punos", levels: Dictionary = {}) -> Run:
	return Run.create(style, levels, {}, [], &"cometa", Dice.seeded(number))


## Juega con el bot hasta la sala pedida, sin dejar que el héroe caiga.
func _play_to(run: Run, room: int) -> void:
	var bot := Bot.new(0.7)
	for i: int in 200000:
		if run.room >= room:
			return
		run.hero.hp = run.hero.max_hp
		run.step(TICK, bot.drive(run))
		run.events.clear()


# ---------- datos ----------

func _catalog_is_complete() -> void:
	var c: Catalog = GameData.catalog
	_check(c.styles.size() == 3 and c.allies.size() == 4 and c.mentors.size() >= 4, "estilos, aliados y mentores")
	for b: BoonData in c.boons:
		_check(not b.title.is_empty() and not b.describe(0).contains("{"), "texto del don %s" % b.id)
	for s: StyleData in c.styles:
		_check(c.hero(s.hero) != null, "héroe del estilo %s" % s.id)
	for v: VowData in c.vows:
		_check(v.costs.size() == v.values.size() and v.max_rank() > 0 and not v.describe(1).contains("{"), "condición %s" % v.id)
	for a: CharmData in c.charms:
		_check(not a.describe().contains("{") and (a.mentor == &"" or c.mentor(a.mentor) != null), "amuleto %s" % a.id)
	for t: TechniqueData in c.techniques:
		_check(t.costs.size() == t.values.size() and c.style(t.style) != null and not t.describe(1).contains("{"), "técnica %s" % t.id)
	for s: StyleData in c.styles:
		_check(c.techniques_of(s.id).size() == 3, "tres técnicas de %s" % s.id)
	for clause: ClauseData in c.prices + c.gifts:
		_check(clause.values.size() == 3 and clause.value(2) > 0 and not clause.describe(1).contains("{"), "cláusula %s" % clause.id)
	for i: int in c.mentors.size():   # cada pareja de mentores tiene su sinergia
		for j: int in i:
			_check(c.duos.any(func(d: BoonData) -> bool: return d.mentors.has(c.mentors[i].id) and d.mentors.has(c.mentors[j].id)), "sinergia de %s y %s" % [c.mentors[i].id, c.mentors[j].id])
	_check(c.mentor(c.dealer.id) == null and Atlas.FACES.has(c.dealer.id), "Trueque tiene cara y no da dones")
	for icon: StringName in c.techniques.map(func(t: TechniqueData) -> StringName: return t.icon) + c.modules.map(func(m: ModuleData) -> StringName: return m.icon) + (c.prices + c.gifts).map(func(l: ClauseData) -> StringName: return l.icon) + [c.dealer.icon]:
		_check(Atlas.ICONS.has(icon), "icono %s" % icon)
	for icon: StringName in c.vows.map(func(v: VowData) -> StringName: return v.icon) + c.charms.map(func(a: CharmData) -> StringName: return a.icon):
		_check(Atlas.ICONS.has(icon), "icono %s" % icon)


# ---------- reglas ----------

func _same_seed_same_game() -> void:
	var ends: PackedStringArray = []
	for i: int in 2:
		seed(5)
		var run: Run = _new_run(5)
		_play_to(run, 4)
		ends.append("%s %d %.3f %s" % [run.room, run.kills, run.time, run.hero.pos])
		run.dispose()
	_check(ends[0] == ends[1], "dos partidas iguales con la misma semilla: %s / %s" % [ends[0], ends[1]])


func _snapshot_resumes() -> void:
	var run: Run = _new_run(3)
	_play_to(run, 5)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(run.snapshot()))   # como si viniera del disco
	var back: Run = Run.resume(saved)
	_check(back != null, "la partida guardada se abre")
	if back:
		_check(back.room == run.room and back.credits == run.credits and back.hero.max_hp == run.hero.max_hp, "sala, créditos y vida")
		_check(back.boons == run.boons and back.perks.keys() == run.perks.keys(), "dones y módulos")
		_play_to(back, 6)
		_check(back.room == 6, "se puede seguir jugando")
		back.dispose()
	run.dispose()


func _broken_snapshot_is_refused() -> void:
	for bad: Dictionary in [{}, {"v": 1}, {"v": 99, "style": "punos"}]:
		_check(Run.resume(bad) == null, "se rechaza %s" % bad)


func _boon_replaces_slot() -> void:
	var run: Run = _new_run()
	var attacks: Array[BoonData] = GameData.catalog.boons.filter(func(b: BoonData) -> bool: return b.slot == &"attack")
	for b: BoonData in attacks.slice(0, 2):
		var offer := Sim.Offer.new(&"boon")
		var c := Sim.Choice.new()
		c.boon = b
		offer.choices = [c]
		run._open(offer)
		_check(run.choose(0), "se elige %s" % b.id)
	_check(run.boons.size() == 1 and run.boons.has(attacks[1].id), "un solo don por ranura")
	_check(run.phase == &"playing", "vuelve el combate")
	run.dispose()


func _shop_charges_once() -> void:
	var run: Run = _new_run()
	run.credits = 1000
	run._open(RoomFactory.shop_offer(run))
	var c: Sim.Choice = run.offer.choices[0]
	_check(run.choose(0) and run.credits == 1000 - c.cost, "cobra el precio")
	_check(not run.choose(0) and run.credits == 1000 - c.cost, "no cobra dos veces")
	run.credits = 0
	_check(not run.choose(1), "sin créditos no hay compra")
	run.dispose()


func _doors_open() -> void:
	var run: Run = _new_run()
	var bot := Bot.new(0.7)
	for i: int in 60000:
		run.hero.hp = run.hero.max_hp
		run.step(TICK, bot.drive(run))
		if run.stage == &"doors":
			break
	for i: int in 90:
		run.step(TICK, Sim.Controls.new())
	_check(run.doors.size() >= 1 and run.doors[0].age > 0.7, "las puertas terminan de abrirse")
	run.dispose()


func _dash_is_invulnerable() -> void:
	var run: Run = _new_run()
	var c := Sim.Controls.new()
	c.move = Vector2.RIGHT
	for i: int in 100:
		run.step(TICK, c)
	var from: Vector2 = run.hero.pos
	c.dash = true
	run.step(TICK, c)
	_check(run.hero.invuln > 0.0, "la esquiva protege")
	_check(run.hero.dashes == 0, "gasta la esquiva")
	c.dash = false
	for i: int in 20:
		run.step(TICK, c)
	_check(run.hero.pos.x - from.x > 30.0, "avanza de golpe")
	run.dispose()


func _limit_burns_out() -> void:
	var run: Run = _new_run()
	var c := Sim.Controls.new()
	for i: int in 80:
		run.step(TICK, c)
	run.hero.limit = 100.0
	c.over = true
	run.step(TICK, c)
	c.over = false
	_check(run.hero.over, "el Límite se enciende")
	var hp: int = run.hero.hp
	for i: int in 6000:
		if run.hero.strain > 0.0:
			break
		run.hero.invuln = 1.0   # aísla la prueba de los golpes de la sala
		run.step(TICK, c)
	_check(run.hero.strain > 0.0 and not run.hero.over, "agotarlo pasa factura")
	_check(run.hero.hp < hp, "y quita vida")
	run.dispose()


## Sala vacía con un solo rival quieto delante del héroe.
func _arena_with(style: StringName, kind: StringName = &"brute", oath: Dictionary[StringName, int] = {}, charm: StringName = &"") -> Run:
	var run: Run = Run.create(style, {}, oath, [], &"cometa", Dice.seeded(7), charm)
	run.packs = []
	run.remaining = 9
	run.stage = &"fight"
	run.stage_time = 0.0
	run._appear(Sim.Spec.new(kind), GameData.catalog.foe(kind), run.hero.pos + Vector2(36, 0), 5000)
	run.enemies[0].wait = 99.0
	run.events.clear()
	return run


func _count(run: Run, kind: StringName) -> int:
	return run.events.filter(func(e: Sim.Event) -> bool: return e.kind == kind).size()


## Un toque suelto poco antes de poder pegar, o durante la esquiva, no se pierde.
func _early_attack_is_kept() -> void:
	for first: StringName in [&"fire", &"dash"]:
		for wait: int in [2, 10, 16]:
			var run: Run = _arena_with(&"punos")
			var c := Sim.Controls.new()
			c.set(first, true)
			run.step(TICK, c)
			c.set(first, false)
			for i: int in (8 if first == &"fire" else 0) + wait:
				run.step(TICK, c)
			var before: int = _count(run, &"swing")
			c.fire = true
			run.step(TICK, c)
			c.fire = false
			for i: int in 60:
				run.step(TICK, c)
			_check(_count(run, &"swing") == before + 1, "toque tras %s, %d pasos" % [first, wait])
			run.dispose()


func _releasing_attack_stops() -> void:
	var run: Run = _arena_with(&"punos")
	var c := Sim.Controls.new()
	c.fire = true
	for i: int in 70:
		run.step(TICK, c)
	c.fire = false
	var before: int = _count(run, &"swing")
	for i: int in 120:
		run.step(TICK, c)
	_check(before > 1 and _count(run, &"swing") == before, "soltar el botón corta el combo")
	run.dispose()


func _strong_hits_freeze_once() -> void:
	for pair: Array in [[&"punos", &"special"], [&"punos", &"shock"], [&"prisma", &"fire"]]:
		var run: Run = _arena_with(pair[0])
		run._appear(Sim.Spec.new(&"brute"), GameData.catalog.foe(&"brute"), run.hero.pos + Vector2(62, 0), 5000)
		if pair[1] == &"fire":
			run.arsenal.combo = 2
			run.arsenal.combo_time = 0.4
		var c := Sim.Controls.new()
		c.set(pair[1], true)
		var stops: int = 0
		var was: float = 0.0
		for i: int in 90:
			run.step(TICK, c)
			c.set(pair[1], false)
			stops += 1 if run.freeze > was else 0
			was = run.freeze
		_check(stops == 1, "%s de %s congela una vez, no %d" % [pair[1], pair[0], stops])
		run.dispose()


func _oath_changes_rules() -> void:
	var plain: Run = _arena_with(&"punos")
	var hard: Run = _arena_with(&"punos", &"brute", {&"dureza": 3, &"golpes": 3, &"prisa": 2, &"horda": 2, &"curas": 2, &"precios": 2, &"titan": 1})
	_check(is_equal_approx(hard.foe_damage, plain.foe_damage * 2.0), "daño de los rivales")
	_check(is_equal_approx(hard.pace(hard.enemies[0]), 1.3) and is_equal_approx(plain.pace(plain.enemies[0]), 1.0), "ritmo de los rivales")
	_check(is_equal_approx(hard.rage_at, 0.75) and is_equal_approx(plain.rage_at, 0.5), "furia del Titán")
	_check(RoomFactory.shop_offer(hard).choices[0].cost == 72, "precio del botiquín")
	for run: Run in [plain, hard]:
		run.hero.hp = 10
		for i: int in 10:
			run.heal(5)
	_check(plain.hero.hp == 60 and hard.hero.hp == 25, "curas: %d y %d" % [plain.hero.hp, hard.hero.hp])
	var sizes: PackedInt32Array = [0, 0]
	for room: int in range(1, 11):
		plain.room = room
		hard.room = room
		for pack: Array in RoomFactory._build_packs(plain):
			sizes[0] += pack.size()
		for pack: Array in RoomFactory._build_packs(hard):
			sizes[1] += pack.size()
			_check(pack.size() <= RoomFactory.SPAWNS.size(), "caben todos en la sala")
	_check(sizes[1] > sizes[0] * 1.25, "más rivales: %d y %d" % [sizes[0], sizes[1]])
	plain.dispose()
	hard.dispose()


func _overtime_hurts() -> void:
	var run: Run = _arena_with(&"punos", &"brute", {&"reloj": 1})
	var c := Sim.Controls.new()
	_check(is_equal_approx(run.time_left, 45.0), "45 segundos por combate")
	run.time_left = 0.5
	var hp: int = run.hero.hp
	for i: int in 50:
		run.step(TICK, c)
	_check(run.hero.hp == hp, "con tiempo no duele")
	for i: int in 260:
		run.step(TICK, c)
	_check(run.hero.hp == hp - Run.OVERTIME_DAMAGE * 3, "sin tiempo quita vida cada segundo: %d" % (hp - run.hero.hp))
	run.dispose()


func _charms_work() -> void:
	for m: MentorData in GameData.catalog.mentors:
		var run: Run = Run.create(&"punos", {}, {}, [], &"cometa", Dice.seeded(11), m.id)
		_check(run.door.reward.mentor == m.id, "%s da el primer don" % m.id)
		var offer: Sim.Offer = RoomFactory.boon_offer(run, m.id, 0.0)
		_check(offer.choices.all(func(c: Sim.Choice) -> bool: return c.tier >= 1), "y es raro o mejor")
		_check(run.charm_used and Run.resume(JSON.parse_string(JSON.stringify(run.snapshot()))).charm_used, "una sola vez, también al continuar")
		run.dispose()
	var rich: Run = _arena_with(&"punos", &"brute", {}, &"vale")
	_check(rich.credits == 80, "créditos del vale")
	rich.dispose()
	var fast: Run = _arena_with(&"punos", &"brute", {}, &"silbato")
	AllySquad.call_ally(fast)
	_check(fast.call_wait < GameData.CALL_TIME * 0.75, "el aliado vuelve antes")
	fast.dispose()
	var saved: Run = _arena_with(&"punos", &"brute", {}, &"cristal")
	for hp: int in [30, 0]:
		saved.hero.hp = 0
		saved.step(TICK, Sim.Controls.new())
		_check(saved.hero.hp == hp, "la esquirla levanta una vez")
	_check(saved.phase == &"lost", "y la segunda caída es la última")
	saved.dispose()


## Ataca sin moverse y devuelve el daño hecho a cada rival.
func _pound(run: Run, seconds: float, key: StringName = &"fire") -> Array[int]:
	var c := Sim.Controls.new()
	c.has_aim = true
	c.set(key, true)
	for i: int in int(seconds / TICK):
		c.aim = run.hero.pos + Vector2(90, 0)
		run.step(TICK, c)
	var out: Array[int] = []
	for e: Foe in run.enemies:
		out.append(5000 - e.hp)
	return out


func _add_foe(run: Run, offset: Vector2, kind: StringName = &"brute") -> Foe:
	run._appear(Sim.Spec.new(kind), GameData.catalog.foe(kind), run.hero.pos + offset, 5000)
	run.enemies.back().wait = 99.0
	return run.enemies.back()


func _techniques_change_attacks() -> void:
	for t: TechniqueData in GameData.catalog.techniques:
		var plain: Run = _arena_with(t.style)
		var skilled: Run = _arena_with(t.style)
		for run: Run in [plain, skilled]:   # el segundo, fuera de la línea de tiro
			_add_foe(run, Vector2(60, -70))
		skilled.equip(t.id, 2)
		_check(skilled.arsenal.technique == t.id and skilled.arsenal.rank == 2, "se equipa %s" % t.id)
		var key: StringName = &"special" if t.id == &"embestida" else &"dash" if t.id == &"reflejo" else &"fire"
		var a: Array[int] = _pound(plain, 1.5, key)
		var b: Array[int] = _pound(skilled, 1.5, key)
		_check(b[0] > 0 and (a != b or plain.shots.size() != skilled.shots.size()), "%s hace daño y no pega como siempre: %s / %s" % [t.id, a, b])
		plain.dispose()
		skilled.dispose()
	var wrong: Run = _arena_with(&"canon")
	wrong.equip(&"martillo", 3)
	_check(wrong.arsenal.technique == &"", "una técnica de otro estilo no vale")
	wrong.dispose()
	# Rebote: alcanza a quien no está en la línea de tiro
	var run: Run = _arena_with(&"canon")
	_add_foe(run, Vector2(36, -60))
	run.equip(&"rebote", 1)
	_check(_pound(run, 0.5)[1] > 0, "el disparo rebota")
	run.dispose()
	# Tiro largo: más daño cuanto más lejos
	var hits: Array[int] = []
	for x: float in [40.0, 230.0]:
		run = _arena_with(&"canon")
		run.enemies.clear()
		_add_foe(run, Vector2(x, 0))
		run.equip(&"largo", 3)
		hits.append(_pound(run, 0.5)[0])
		run.dispose()
	_check(hits[1] > hits[0] * 1.3, "de lejos pega más: %s" % [hits])
	# La técnica sigue puesta al continuar la partida
	run = _new_run(3, &"prisma")
	run.equip(&"reflejo", 1)
	var back: Run = Run.resume(JSON.parse_string(JSON.stringify(run.snapshot())))
	_check(back.arsenal.technique == &"reflejo" and back.arsenal.rank == 1 and back.hero.max_dashes == run.hero.max_dashes, "técnica al continuar")
	run.dispose()
	back.dispose()


func _technique_modules_add_up() -> void:
	for pair: Array in [[&"punos", &"racha"], [&"punos", &"grieta"], [&"canon", &"explosivo"], [&"canon", &"cadencia"], [&"prisma", &"lanza"], [&"prisma", &"filo"]]:
		var plain: Run = _arena_with(pair[0])
		var better: Run = _arena_with(pair[0])
		better.add_module(pair[1])
		var a: int = _pound(plain, 3.0)[0]
		var b: int = _pound(better, 3.0)[0]
		_check(b > a, "%s suma daño: %d y %d" % [pair[1], a, b])
		plain.dispose()
		better.dispose()
	var run: Run = _arena_with(&"punos")
	run.add_module(&"vendas")
	run.hero.hp = 50
	_pound(run, 2.0)
	_check(run.hero.hp > 50 and run.hero.hp < 55, "los remates curan un poco: %d" % run.hero.hp)
	run.dispose()
	run = _arena_with(&"canon")
	run.enemies.clear()
	_add_foe(run, Vector2(120, 26))
	run.add_module(&"guia")
	_check(_pound(run, 1.5)[0] > 0, "el disparo se curva")
	run.dispose()
	for pair: Array in [[&"coraza", &"hurt"], [&"corona", &"shock"]]:
		run = _arena_with(&"prisma")
		run.add_module(pair[0])
		run.hero.invuln = 0.0
		if pair[1] == &"hurt":
			run.hurt(5)
			_pound(run, 0.3, &"ally")
		else:
			_pound(run, 0.3, &"shock")
		_check(_count(run, &"spike") >= 1, "%s hace brotar púas" % pair[0])
		run.dispose()


func _own_modules_show_up() -> void:
	for s: StyleData in GameData.catalog.styles:
		for i: int in 25:
			var run: Run = _new_run(100 + i, s.id)
			var picks: Array[Sim.Choice] = RoomFactory.module_offer(run).choices
			var ids: Dictionary = {}
			for c: Sim.Choice in picks:
				ids[c.module.id] = true
			_check(ids.size() == 3 and picks.any(func(c: Sim.Choice) -> bool: return c.module.style == s.id) and picks.all(func(c: Sim.Choice) -> bool: return c.module.style == s.id or c.module.style == &""), "tres módulos distintos y uno propio de %s" % s.id)
			run.dispose()


func _duos_react() -> void:
	var run: Run = _arena_with(&"punos")
	var foe: Foe = run.enemies[0]
	run.chill(foe, 3.0)
	run._burn(foe, 7.0, 3.0)
	_check(_count(run, &"steam") == 0, "sin la sinergia no hay vapor")
	run.boons[&"choque_termico"] = 3
	run._burn(foe, 7.0, 3.0)
	run.chill(foe, 3.0)
	_check(_count(run, &"steam") == 1 and foe.hp < 5000, "revienta una vez y descansa")
	run.dispose()
	run = _arena_with(&"punos")
	var far: Foe = _add_foe(run, Vector2(120, 0))
	run._chain(run.enemies[0], 1, 10.0)
	var weak: int = 5000 - far.hp
	run.boons[&"electroiman"] = 3
	far.hp = 5000
	run._chain(run.enemies[0], 1, 10.0)
	_check(5000 - far.hp == roundi(weak * 1.5) and far.knockback > 0.0 and cos(far.direction) < 0.0, "el rayo pega más y atrae")
	run.boons.erase(&"electroiman")
	run.boons[&"nevada_attack"] = 0
	run.boons[&"fogon_attack"] = 0
	_check(RoomFactory._duo_for(run, &"nevada").id == &"choque_termico", "se ofrece con un don de cada mentor")
	run.dispose()


func _deal(run: Run, price: StringName, gift: StringName, tier: int = 1) -> Sim.Deal:
	var d := Sim.Deal.new(GameData.catalog.price(price), GameData.catalog.gift(gift), tier, RoomFactory.DEAL_LENGTH[tier])
	run.deals.append(d)
	return d


func _deals_cost_then_pay() -> void:
	for i: int in 40:
		var fresh: Run = _new_run(200 + i)
		var offer: Sim.Offer = RoomFactory.deal_offer(fresh, 0.7)
		var seen: Dictionary = {}
		for c: Sim.Choice in offer.choices:
			seen[c.deal.price.id] = true
			seen[c.deal.gift.id] = true
			_check(c.deal.gift.value(c.tier) > 0, "el premio vale algo")
		_check(offer.choices.size() == 3 and seen.size() == 6 and not offer.line.is_empty(), "tres tratos sin repetir")
		fresh.dispose()
	var run: Run = _arena_with(&"punos")
	run.hero.invuln = 0.0
	run.hurt(20)
	var normal: int = 100 - run.hero.hp
	var deal: Sim.Deal = _deal(run, &"fragil", &"temple")
	run.hero.hp = 100
	run.hero.invuln = 0.0
	run.hurt(20)
	_check(absi(100 - run.hero.hp - roundi(normal * 1.45)) <= 1, "Piel de cristal: %d y %d" % [normal, 100 - run.hero.hp])
	run._advance_deals()
	run._advance_deals()
	_check(deal.left == 1 and run.price(&"fragil") == 45 and run.hero.max_hp == 100, "aún se paga")
	run._advance_deals()
	_check(deal.left == 0 and run.price(&"fragil") == 0 and run.hero.max_hp == 135 and _count(run, &"settled") == 1, "y después se cobra")
	run._advance_deals()
	_check(run.hero.max_hp == 135, "una sola vez")
	run.dispose()
	run = _arena_with(&"punos")
	_deal(run, &"sangria", &"empuje")
	run.hero.hp = 2
	_pound(run, 0.1, &"special")
	_check(run.hero.hp == 1 and run.phase == &"playing", "la cuota de sangre nunca remata")
	_deal(run, &"silencio", &"brio")
	AllySquad.call_ally(run)
	run.add_charge(50.0)
	_check(run.helper == null and run.hero.charge < 50.0, "sin cobertura no hay aliado ni definitiva")
	_deal(run, &"torpe", &"soltura", 2)
	_check(is_equal_approx(run.dash_time, run.hero.max_dash * 2.2), "la esquiva tarda más")
	for i: int in 3:
		run._advance_deals()
	_check(run.hero.max_dashes == 2 and is_equal_approx(run.attack_power, 1.3) and run.gift(&"empuje") == 50, "premios que se quedan")
	run.dispose()


## Trueque no aparece antes de tiempo ni cuando ya no se podría cobrar.
func _deals_survive_saving() -> void:
	var rooms: Dictionary[int, bool] = {}
	for i: int in 200:
		var run: Run = _new_run(300 + i)
		for room: int in [1, 2, 3, 5, 7, 8]:
			run.room = room
			var doors: Array[Sim.Door] = RoomFactory.doors(run)
			_check(doors.size() <= 3, "caben las puertas")
			if doors.any(func(d: Sim.Door) -> bool: return d.reward.type == &"deal"):
				rooms[room + 1] = true
				_check(run.deal_seen, "y se apunta")
		run.dispose()
	_check(rooms.keys().all(func(room: int) -> bool: return RoomFactory.DEAL_ROOMS.has(room)) and rooms.size() == 2, "salas de Trueque: %s" % [rooms.keys()])
	var run: Run = _new_run(3)
	_deal(run, &"flojo", &"brio")
	_deal(run, &"tumulto", &"soltura", 2).left = 0
	run._add_dash()
	run.deal_seen = true
	var back: Run = Run.resume(JSON.parse_string(JSON.stringify(run.snapshot())))
	_check(back.deals.size() == 2 and back.price(&"flojo") == 25 and back.deals[0].left == 3 and back.deal_seen, "el trato en curso sigue")
	_check(back.hero.max_dashes == 2 and back.price(&"tumulto") == 0 and back.gift(&"soltura") == 1, "y el cumplido también")
	back.dispose()
	run.dispose()


func _support_softens_hits() -> void:
	var p := Progress.new()
	_check(is_equal_approx(p.support_power(), 0.2), "empieza en el 20 %")
	p.options.support = true
	for i: int in 40:
		var run: Run = _new_run()
		run.phase = &"lost"
		Career.finish(p, run, false)
		run.dispose()
		if i == 0:
			_check(is_equal_approx(p.support_power(), 0.22), "cada derrota suma un 2 %")
	_check(is_equal_approx(p.support_power(), 0.8), "tope del 80 %")
	var lost: PackedInt32Array = []
	for power: float in [0.0, 0.8]:
		var run: Run = _arena_with(&"canon")
		run.support = power
		run.hero.invuln = 0.0
		run.hurt(40)
		lost.append(run.hero.max_hp - run.hero.hp)
		run.dispose()
	_check(lost[0] == 50 and lost[1] == 10, "daño recibido: %s" % lost)


## Las partidas de la v0.6.0 no se pierden: su amenaza pasa a ser juramento.
func _old_threat_becomes_oath() -> void:
	var p: Progress = Progress.from_dict({"cores": 40, "wins": 4, "threat": 2, "max_threat": 3})
	_check(p.oath == {&"dureza": 2, &"golpes": 2} and p.oath_record == 4 and p.cores == 40, "progreso: %s, récord %d" % [p.oath, p.oath_record])
	var run: Run = _new_run(3)
	var old: Dictionary = run.snapshot()
	for key: String in ["oath", "charm", "charm_used", "technique", "technique_rank", "deals", "deal_seen"]:
		old.erase(key)
	old["threat"] = 5
	var back: Run = Run.resume(JSON.parse_string(JSON.stringify(old)))
	_check(back != null and back.vow(&"dureza") == 70 and back.charm == &"", "partida a medias")
	back.dispose()
	run.dispose()


# ---------- carrera y guardado ----------

func _progress_round_trip() -> void:
	var p := Progress.new()
	p.cores = 33
	p.fans = 500
	p.levels["vida"] = 2
	p.costume = &"brasa"
	p.options.music = 0.25
	p.options.shake = 0.0
	p.options.rich = false
	p.options.support = true
	p.support_falls = 4
	p.wins = 1
	p.oath = {&"golpes": 2, &"titan": 1}
	p.oath_record = 5
	p.charm = &"vale"
	Career.deal_missions(p)
	p.missions[0].count = 2
	var back: Progress = Progress.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	_check(back.cores == 33 and back.level_of(&"vida") == 2 and back.costume == &"brasa", "núcleos, mejoras y traje")
	_check(is_equal_approx(back.options.music, 0.25) and is_zero_approx(back.options.shake) and back.options.support and not back.options.rich, "opciones")
	_check(Progress.from_dict({"options": {"shake": 0.5}}).options.rich, "resplandor activo en partidas anteriores")
	_check(back.oath == p.oath and back.oath_record == 5 and back.charm == &"vale" and back.support_falls == 4, "juramento, amuleto y Modo Apoyo")
	_check(back.missions.size() == 3 and back.missions[0].count == 2 and back.missions[0].id == p.missions[0].id, "misiones")


func _progress_ignores_garbage() -> void:
	var p: Progress = Progress.from_dict({"cores": "muchos", "fans": -5, "style": "prisma", "costume": "oro", "ally": 7, "levels": {"vida": 99}, "missions": [["nada", 1], 3], "run": [], "options": {"music": 40, "muted": "sí"}, "threat": 9, "charm": "cristal", "support_falls": -3})
	_check(p.cores == 0 and p.fans == 0 and p.oath.is_empty() and p.support_falls == 0, "números imposibles")
	_check(p.style == &"punos" and p.costume == &"cenit" and p.ally == &"cometa" and p.charm == &"", "nada bloqueado se cuela")
	_check(p.level_of(&"vida") == GameData.catalog.upgrade(&"vida").costs.size(), "nivel recortado al máximo")
	_check(p.missions.is_empty() and p.run.is_empty(), "misiones y partida rotas")
	_check(is_equal_approx(p.options.music, 1.0) and not p.options.muted, "opciones fuera de rango")


func _upgrades_cost_cores() -> void:
	var p := Progress.new()
	var u: UpgradeData = GameData.catalog.upgrades[0]
	_check(not Career.buy(p, u), "sin núcleos no se compra")
	p.cores = 10000
	for price: int in u.costs:
		_check(Career.price_of(p, u) == price and Career.buy(p, u), "nivel de %d núcleos" % price)
	_check(Career.price_of(p, u) == -1 and not Career.buy(p, u), "al máximo ya no se compra")


func _techniques_cost_cores() -> void:
	var p := Progress.new()
	var t: TechniqueData = GameData.catalog.technique(&"martillo")
	_check(not Career.train(p, t) and p.technique_for(&"punos") == &"", "sin núcleos no hay técnica")
	p.cores = 1000
	for rank: int in t.max_rank():
		_check(Career.train(p, t) and p.technique_rank(t.id) == rank + 1, "rango %d" % (rank + 1))
	_check(not Career.train(p, t) and p.cores == 1000 - 190 and p.technique_for(&"punos") == t.id, "al máximo no cobra más")
	var back: Progress = Progress.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	_check(back.technique_rank(t.id) == 3 and back.technique_for(&"punos") == t.id and back.technique_for(&"canon") == &"", "se guarda por estilo")
	var bad: Progress = Progress.from_dict({"techniques": {"martillo": 99, "nada": 2, "rebote": "sí"}, "technique_of": {"punos": "rebote", "canon": "rebote"}})
	_check(bad.techniques == ({"martillo": 3} as Dictionary[String, int]) and bad.technique_of.is_empty(), "nada que no tengas se cuela: %s %s" % [bad.techniques, bad.technique_of])


func _winning_pays() -> void:
	var p := Progress.new()
	var run: Run = _new_run()
	run.phase = &"won"
	run.room = 11
	run.cores_won = 50
	var s: Career.Summary = Career.finish(p, run, false)
	_check(s.won and s.fans >= 60 and p.fans == s.fans and p.cores >= 50, "seguidores y núcleos")
	_check(p.wins == 1 and p.runs == 1 and s.opened_oath and Career.is_oath_open(p), "la primera victoria abre el juramento")
	_check(s.place_after < s.place_before, "sube en el ranking")
	run.dispose()


func _oath_pays_more() -> void:
	var p := Progress.new()
	p.wins = 1
	for bonus: int in [40, 0]:   # el récord solo se paga una vez
		var run: Run = _new_run()
		run.oath = {&"golpes": 3, &"dureza": 1}
		run.phase = &"won"
		run.cores_won = 100
		var s: Career.Summary = Career.finish(p, run, false)
		_check(s.oath == 5 and s.cores == 140 and s.record_cores == bonus and p.oath_record == 5, "premio de %d puntos: %d y %d" % [s.oath, s.cores, s.record_cores])
		run.dispose()


func _missions_refill() -> void:
	var p := Progress.new()
	Career.deal_missions(p)
	var run: Run = _new_run()
	run.stats.rescued = 99
	var s: Career.Summary = Career.finish(p, run, true)
	_check(s.missions.any(func(r: Career.Result) -> bool: return r.done), "se cumple la de rescates")
	_check(p.missions.size() == 3 and p.missions_done >= 1, "llega otra en su lugar")
	run.dispose()


func _save_survives_corruption() -> void:
	var save: Node = (load("res://autoload/save.gd") as GDScript).new()
	save.folder = "user://pruebas/guardado"
	DirAccess.make_dir_recursive_absolute(save.folder)
	save.data.cores = 11
	save.store()
	save.data.cores = 22
	save.store()
	save.recover()
	_check(save.data.cores == 22, "lee lo último que se guardó")
	FileAccess.open(save.folder.path_join(save.FILE), FileAccess.WRITE).store_string("{ esto no es json")
	save.recover()
	_check(save.data.cores == 11, "con el archivo roto usa la copia")
	save.free()
