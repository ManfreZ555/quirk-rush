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
		_progress_round_trip, _progress_ignores_garbage, _upgrades_cost_cores, _winning_pays, _missions_refill, _save_survives_corruption,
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
	return Run.create(style, levels, 0, [], &"cometa", Dice.seeded(number))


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


# ---------- carrera y guardado ----------

func _progress_round_trip() -> void:
	var p := Progress.new()
	p.cores = 33
	p.fans = 500
	p.levels["vida"] = 2
	p.costume = &"brasa"
	p.options.music = 0.25
	p.options.shake = 0.0
	Career.deal_missions(p)
	p.missions[0].count = 2
	var back: Progress = Progress.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	_check(back.cores == 33 and back.level_of(&"vida") == 2 and back.costume == &"brasa", "núcleos, mejoras y traje")
	_check(is_equal_approx(back.options.music, 0.25) and is_zero_approx(back.options.shake), "opciones")
	_check(back.missions.size() == 3 and back.missions[0].count == 2 and back.missions[0].id == p.missions[0].id, "misiones")


func _progress_ignores_garbage() -> void:
	var p: Progress = Progress.from_dict({"cores": "muchos", "fans": -5, "style": "prisma", "costume": "oro", "ally": 7, "levels": {"vida": 99}, "missions": [["nada", 1], 3], "run": [], "options": {"music": 40, "muted": "sí"}, "threat": 9})
	_check(p.cores == 0 and p.fans == 0 and p.threat == 0, "números imposibles")
	_check(p.style == &"punos" and p.costume == &"cenit" and p.ally == &"cometa", "nada bloqueado se cuela")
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


func _winning_pays() -> void:
	var p := Progress.new()
	var run: Run = _new_run()
	run.phase = &"won"
	run.room = 11
	run.cores_won = 50
	var s: Career.Summary = Career.finish(p, run, false)
	_check(s.won and s.fans >= 60 and p.fans == s.fans and p.cores >= 50, "seguidores y núcleos")
	_check(p.wins == 1 and p.runs == 1 and p.max_threat == 1 and s.unlocked_threat == 1, "sube la amenaza")
	_check(s.place_after < s.place_before, "sube en el ranking")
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
