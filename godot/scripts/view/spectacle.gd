class_name Spectacle
extends Node
## Convierte los avisos de las reglas en luz, partículas, temblor y gritos.

signal shaken(power: float, zoom: float)
signal flashed(power: float, color: Color)
signal paneled(at: Vector2, who: Actor)     ## Viñeta en blanco y negro.
signal cheered(seconds: float)              ## El público del Festival salta.

const TEXT_COLORS: Dictionary[StringName, Color] = {&"burn": Color("ff9b3d"), &"chain": Color("ffee7a"), &"dash": Color("9df5ff"), &"slam": Color("d9a8ff"), &"blast": Color("ffb066"), &"armor": Color("ffcf4a"), &"special": Color("8dffe9"), &"hazard": Color("ffcf4a"), &"ult": Color("ffe27a")}
const HIT_WORDS: PackedStringArray = ["¡PAM!", "¡ZAS!", "¡CRAC!", "¡BUM!"]
const BOOM_SMOKE: String = "5c4a6e 3d3355 241a38"
const VILLAIN_SMOKE: String = "98274e 581e49 2c0f2e"

@export var dust: Dust
@export var decals: Decals
@export var captions: Captions

var effects: Effects
var run: Run
var views: Dictionary[Actor, ActorView] = {}
var clock: float = 0.0
var _block_said: float = 0.0


func react(e: Sim.Event) -> void:
	var from_hero: Vector2 = e.pos - run.hero.pos
	var away: float = from_hero.angle()
	match e.kind:
		&"swing", &"lance", &"punch", &"shoot", &"special", &"charge", &"dash", &"shock", &"ult": _react_hero(e)
		&"hit": _hit(e, away)
		&"death": _death(e, away)
		&"hurt", &"heal", &"coin", &"core", &"ready", &"revive", &"over", &"overoff", &"control", &"strain", &"overtime", &"toll", &"settled", &"denied", &"dodge", &"counter", &"rank", &"perfect": _react_status(e)
		&"strike", &"boom", &"zap", &"chain", &"beam", &"slam", &"quake", &"shatter", &"ice", &"frost", &"steam", &"pull", &"spike", &"spark": _react_impact(e, away)
		&"assist", &"gale", &"halo", &"splat", &"stasis": _react_ally(e)
		_: _react_scene(e)


func ramp_for(slot: String) -> PackedColorArray:
	return Palette.ramp(_ramp_id(slot))


func _ramp_id(slot: String) -> StringName:
	var owner_boon: BoonData = run.slot_owner(slot, &"")
	if owner_boon:
		return owner_boon.mentors[0]
	return &"prisma" if run.hero_id == &"prisma" else &"mint"


func _view(a: Actor) -> ActorView:
	return views.get(a)


# ---------- lo que hace el héroe ----------

func _react_hero(e: Sim.Event) -> void:
	var p: Vector2 = e.pos
	var toward: float = (e.to - p).angle()
	var u := Vector2.from_angle(toward)
	match e.kind:
		&"swing":
			var f: Effects.Fx = effects.add(&"slash", 0.27 if e.n else 0.2, p, e.r)
			f.dir = Geo.angle(p, e.to)
			f.half = e.half
			f.side = e.side
			f.heavy = e.n > 0
			f.ramp = ramp_for("attack")
			if e.n:
				shaken.emit(1.4, 0.0)
				dust.smoke(4, p, 2, 14)
		&"lance":
			var f: Effects.Fx = effects.add(&"lance", 0.2, p, e.r)
			f.dir = e.dir
			f.side = e.side
			f.ramp = ramp_for("attack")
			dust.bits(5, e.to, 13, 70, 45, f.ramp, 2.4, 300.0, 0.4)
		&"punch", &"shoot":
			var ramp: PackedColorArray = Palette.ramp(&"red") if e.kind == &"shoot" else ramp_for("attack")
			effects.star(p + Vector2(u.x * (6.0 if e.r > 20.0 else 21.0), -15.0 + u.y * 18.0), 11, ramp, toward, 0.09)
			dust.burst(3, p + u * Vector2(18, 12), 15, 130, ramp, 30.0, toward, 0.9)
		&"special":
			var ramp: PackedColorArray = ramp_for("special")
			shaken.emit(2.6, 0.012)
			effects.star(p + Vector2(u.x * 24.0, -16.0 + u.y * 18.0), 27, ramp, toward, 0.18)
			dust.burst(16, p + Vector2(u.x * 16.0, 0.0), 15, 260, ramp, 50.0, toward, 1.1)
			dust.smoke(4, p, 2, 12)
		&"dash", &"charge":
			var strong: bool = e.kind == &"charge"
			var ramp: PackedColorArray = ramp_for("special" if strong else "dash")
			dust.smoke(9 if strong else 5, p, 2, 13)
			_view(run.hero).squash(-7.0 if strong else -5.0)
			if strong:
				shaken.emit(2.6, 0.012)
				effects.star(p + Vector2(u.x * 10.0, -16.0 + u.y * 10.0), 27, ramp, toward, 0.18)
				dust.burst(16, p, 15, 260, ramp, 50.0, toward, 0.7)
			for i: int in (14 if strong else 7):
				var at := Vector2(p.x + randf_range(-6.0, 6.0), p.y - randf_range(6.0, 34.0))
				effects.add(&"streak", randf_range(0.2, 0.32), at, randf_range(26.0, 60.0), ramp[1 + i % 2]).dir = toward
		&"shock":
			var ramp: PackedColorArray = ramp_for("shock")
			effects.rings(p, e.r, e.r * 0.16, [ramp[0], ramp[2], ramp[3]], 3, 8, 2, 0.42, 0.05)
			effects.lamp(p, e.r * 1.7, ramp[2], 0.4)
			effects.wave(p, e.r * 1.5, 7.0, 0.42)
			dust.smoke(14, p, 2, 40)
			dust.burst(22, p, 4, 300, ramp, 120.0)
			decals.crack(p + Vector2(run.hero.facing * 11.0, 0.0), 40)
			shaken.emit(5.0, 0.02)
		&"ult": _ultimate(e)


func _ultimate(e: Sim.Event) -> void:
	var gold: PackedColorArray = Palette.ramp(&"gold")
	flashed.emit(1.0, Color("fff7d0"))
	paneled.emit(e.pos + Vector2(0, -20), null)
	if run.hero_id == &"prisma":
		for q: int in 3:
			var n: int = 8 + q * 5
			for i: int in n:
				var a: float = i * TAU / n + q
				_spike(e.pos + Vector2(cos(a), sin(a) * Geo.FLAT) * (60.0 + q * 62.0), 26.0 + q * 4.0, Palette.ramp(&"prisma"), i, 0.7, q * 0.07)
	effects.add(&"ult", 0.95, e.pos, e.r)
	effects.rings(e.pos, e.r, e.r * 0.14, gold, 4, 12, 2, 0.6, 0.07)
	effects.lamp(e.pos, 420, Color("ffd034"), 0.8)
	effects.wave(e.pos, e.r * 1.3, 13.0, 0.75)
	dust.burst(40, e.pos, 10, 420, gold, 220.0, INF, 1.2, 0.8)
	decals.crack(e.pos, 90)
	shaken.emit(9.0, 0.07)


# ---------- golpes y bajas ----------

func _hit(e: Sim.Event, away: float) -> void:
	var heavy: bool = e.n >= 30
	var burn: bool = e.src == &"burn"
	var v: ActorView = _view(e.who)
	if v and not burn:
		v.struck(cos(away) * (0.34 if heavy else 0.16), 9.0 if heavy else 5.0)
	var size: float = 13.0 if burn or e.src == &"chain" else 26.0 if e.n >= 60 else 21.0 if heavy else 16.0
	captions.say(str(e.n), e.pos + Vector2(randf_range(-9.0, 9.0), -32.0), TEXT_COLORS.get(e.src, Color.WHITE), size, Vector2(cos(away) * 26.0 + randf_range(-13.0, 13.0), -74.0))
	if burn:
		dust.ember(e.pos, 14, 40, 0.5)
		return
	if heavy and e.src != &"assist" and randf() < (0.8 if e.n >= 60 else 0.28):
		var word: String = "¡BOOOM!" if e.src == &"ult" else HIT_WORDS[randi() % 4]
		captions.shout(word, e.pos + Vector2(randf_range(-20.0, 20.0), -58.0), ramp_for("attack")[3], 25.0 if e.n >= 60 else 19.0)
	var ramp: PackedColorArray = ramp_for("attack") if e.src == &"attack" else Palette.ramp(&"centella" if e.src == &"chain" else &"gold" if e.src == &"armor" else &"mint")
	effects.star(e.pos + Vector2(-cos(away) * 6.0, -15.0), 21.0 if heavy else 13.0, ramp, randf() * 3.0, 0.2 if heavy else 0.13)
	dust.burst(13 if heavy else 6, e.pos, 15, 250.0 if heavy else 170.0, ramp.slice(0, 4), 70.0, away, 1.5)
	if heavy:
		shaken.emit(1.6, 0.0)


func _death(e: Sim.Event, away: float) -> void:
	var f: Foe = e.who as Foe
	if f.kind == &"boss":
		shaken.emit(6.0, 0.06)
		flashed.emit(0.7, Color.WHITE)
		paneled.emit(e.pos + Vector2(0, -30), f)
		return
	if f.kind == &"sombra" or f.kind == &"escudo":   # son personas: se retiran entre humo
		dust.smoke(18, e.pos, 14, 30, VILLAIN_SMOKE, 0.7, 34.0)
		effects.ring(e.pos, 40, Color("e23355"), 4, 0.35)
		captions.say("¡FUERA!", e.pos + Vector2(0, -44), Color("ffb3b8"), 16.0, Vector2(0, -40))
		return
	var brute: bool = f.kind == &"brute"
	dust.shatter(f.kind, 2 if f.frozen > 0.0 else 1 if f.elite else 0, f.facing, e.pos, 95.0 + minf(120.0, f.knockback * 0.4), away, 9 if brute else 7)
	_boom(e.pos, 14, e.r * (2.3 if brute else 1.9), &"nevada" if f.frozen > 0.0 or f.chill > 0.0 else &"contrapeso" if f.elite else &"fogon")
	if brute or f.elite:
		shaken.emit(3.4, 0.0)


func _boom(at: Vector2, z: float, size: float, blast: StringName, on_floor: bool = true) -> void:
	var ramp: PackedColorArray = Palette.ramp(blast)
	var f: Effects.Fx = effects.add(&"blast", 0.52, at, size)
	f.z = z
	f.blast = blast
	f.seed = randi() % 2
	f.flip = randf() < 0.5
	effects.lamp(at, size * 2.6, ramp[2], 0.4)
	dust.burst(roundi(size / 3.0), at, z, size * 4.4, ramp.slice(0, 4), 170.0, INF, 1.2, randf_range(0.5, 0.8))
	if size > 24.0:
		effects.wave(at, size * 2.2, minf(9.0, size * 0.14), 0.4)
	if on_floor:
		effects.ring(at, size * 1.25, ramp[1], 5, 0.34)
		decals.scorch(at, size * 0.55)


func _spike(at: Vector2, r: float, ramp: PackedColorArray, seed_value: float, life: float = 0.55, wait: float = 0.0) -> void:
	var f: Effects.Fx = effects.add(&"spike", life, at, r)
	f.ramp = ramp
	f.seed = seed_value
	f.wait = wait


# ---------- estado del héroe ----------

func _react_status(e: Sim.Event) -> void:
	var p: Vector2 = e.pos
	var gold: PackedColorArray = Palette.ramp(&"gold")
	var limit: PackedColorArray = Palette.ramp(&"limite")
	match e.kind:
		&"hurt":
			var v: ActorView = _view(run.hero)
			v.reel = 1.0
			v.struck(0.0, 7.0)
			captions.say("−%d" % e.n, p + Vector2(0, -42), Color("ff5b74"), 22, Vector2(randf_range(-17.0, 17.0), -92))
			dust.burst(12, p, 16, 190, Palette.ramp(&"red").slice(0, 4))
			shaken.emit(4.6, 0.02)
			flashed.emit(0.34, Color("ff2d4a"))
		&"heal":
			captions.say("+%d" % e.n, p + Vector2(0, -42), Color("7dffb0"), 19, Vector2(0, -74))
			for i: int in 9:
				dust.rising(p + Vector2(randf_range(-13.0, 13.0), 2), randf() * 20.0, randf_range(60.0, 110.0), randf_range(0.5, 0.9), Color("7dffb0") if i % 2 else Color("e4ffef"))
		&"coin":
			dust.coins(clampi(roundi(e.n / 2.0), 2, 16), p)
			if e.n > 40:
				captions.say("+%d CRÉDITOS" % e.n, p + Vector2(0, -46), Color("ffd34c"), 19, Vector2(0, -40), 1.2)
		&"core":
			captions.say("+%d NÚCLEOS" % e.n, p + Vector2(0, -46), Color("c9bfff"), 19, Vector2(0, -40), 1.2)
			dust.burst(18, p, 16, 170, Palette.hexes("a99bff ffffff c9bfff"), 190.0, INF, 1.2, 0.8)
		&"ready":
			captions.say("¡DEFINITIVA!", p + Vector2(0, -50), Palette.GOLD, 20, Vector2(0, -36), 1.1)
			effects.add(&"pillar", 0.5, p, 0, Palette.GOLD)
			dust.burst(16, p, 10, 140, gold, 200.0, INF, 1.2, 0.7)
		&"revive":
			captions.say("¡SEGUNDA OPORTUNIDAD!", p + Vector2(0, -56), Palette.GOLD, 19, Vector2(0, -26), 1.5)
			effects.rings(p, e.r * 1.2, e.r * 0.2, gold, 3, 8, 2, 0.7, 0.1)
			effects.add(&"pillar", 0.8, p, 0, Palette.GOLD)
			flashed.emit(0.8, Color("fff3b0"))
			shaken.emit(6.0, 0.04)
		&"over":
			captions.shout("¡LÍMITE!", p + Vector2(0, -62), Color("1489d6"), 26, true)
			effects.add(&"focus", 0.42, p + Vector2(0, -20), 0, Color("d9fff6"))
			effects.add(&"pillar", 0.5, p, 0, Color("7dffe0"))
			effects.rings(p, e.r * 1.5, e.r * 0.3, limit, 3, 6, 1, 0.4, 0.05)
			effects.wave(p, e.r * 2.2, 7.0, 0.45)
			decals.crack(p, 46)
			dust.burst(22, p, 8, 240, limit, 190.0, INF, 1.2, 0.6)
			shaken.emit(4.0, 0.03)
		&"overoff": effects.ring(p, 34, Color("7dffe0"), 3, 0.3)
		&"control":
			captions.shout("¡CONTROL TOTAL!", p + Vector2(0, -62), Color("e08a12"), 23, true)
			effects.add(&"focus", 0.36, p + Vector2(0, -20), 0, Color("fff3b0"))
			effects.rings(p, e.r, e.r * 0.18, gold, 3, 9, 2, 0.45, 0.05)
			effects.lamp(p, 260, Color("ffd034"), 0.5)
			effects.wave(p, e.r * 1.6, 9.0, 0.5)
			dust.burst(26, p, 10, 330, gold, 150.0, INF, 1.2, 0.6)
			shaken.emit(5.0, 0.03)
		&"strain":
			captions.say("¡LÍMITE SUPERADO!", p + Vector2(0, -52), Color("8fb4ff"), 18, Vector2(0, -34), 1.2)
			captions.say("−%d" % e.n, p + Vector2(0, -36), Color("ff5b74"), 18)
			dust.smoke(12, p, 14, 26)
			dust.burst(14, p, 16, 170, limit)
			_view(run.hero).squash(9.0)
			shaken.emit(4.0, 0.0)
		&"overtime":
			captions.say("¡TIEMPO!  −%d" % e.n, p + Vector2(0, -44), Color("ff5b74"), 17, Vector2(0, -60))
			dust.burst(5, p, 16, 110, Palette.ramp(&"red").slice(0, 4))
			shaken.emit(1.6, 0.0)
		&"toll": captions.say("−%d" % e.n, p + Vector2(0, -42), GameData.catalog.dealer.color, 15, Vector2(randf_range(-17.0, 17.0), -60))
		&"settled":
			var tone: Color = GameData.catalog.dealer.color
			captions.shout("¡TRATO CUMPLIDO!", p + Vector2(0, -64), Color("5f9c14"), 21, true)
			captions.say(e.text, p + Vector2(0, -36), tone, 19, Vector2(0, -20), 2.0)
			effects.rings(p, 110, 24, Palette.ramp(&"trueque"), 3, 8, 2, 0.6, 0.08)
			effects.add(&"pillar", 0.7, p, 0, tone)
			dust.burst(22, p, 10, 220, Palette.ramp(&"trueque"), 190.0, INF, 1.2, 0.7)
		&"denied": captions.say(_denied_text(e.src), p + Vector2(0, -44), Color("8fb4ff"), 14, Vector2(0, -74))
		&"dodge":
			captions.shout("¡ESQUIVA PERFECTA!", p + Vector2(0, -58), Color("1489d6"), 19, true)
			effects.ring(p, 80, Color("d9fff6"), 3, 0.5)
			effects.wave(p, 110, 4.0, 0.4)
			effects.add(&"focus", 0.3, p + Vector2(0, -20), 0, Color("8fdcff"))
			shaken.emit(1.0, 0.025)
		&"counter":
			captions.shout("¡CONTRA!", p + Vector2(0, -60), Color("c22f4a"), 24, true)
			paneled.emit(p + Vector2(0, -18), e.who)
			effects.star(p + Vector2(0, -16), 40, gold, 0.3, 0.26)
			shaken.emit(4.0, 0.025)
		&"rank":
			if e.n > 0:
				captions.shout(GameData.FLAIR_WORDS[e.n], p + Vector2(0, -66), GameData.FLAIR_COLORS[e.n], 17.0 + e.n * 2.0, e.n > 2)
		&"perfect":
			if run.type != &"duel":
				captions.say("SIN UN RASGUÑO  +%d" % e.n, p + Vector2(0, -58), Color("8fdcff"), 17, Vector2(0, -30), 1.5)
			dust.coins(3, p)


func _denied_text(src: StringName) -> String:
	if src == &"ally":
		if run.price(&"silencio"):
			return "SIN COBERTURA"
		return "YA ESTÁ AQUÍ" if run.helper else "EN CAMINO" if run.call_wait > 0.0 else "AHORA NO"
	return "AGOTADO" if run.hero.strain > 0.0 else "SIN ENERGÍA"


# ---------- impactos ----------

func _react_impact(e: Sim.Event, away: float) -> void:
	var p: Vector2 = e.pos
	var r: float = e.r
	match e.kind:
		&"strike":
			effects.ring(p, r * 1.08, Color("ffc9b0"), 6, 0.28)
			effects.add(&"disc", 0.16, p, r, Color("ff5b62"))
			effects.lamp(p, r * 1.8, Palette.RED, 0.25)
			dust.smoke(roundi(r / 6.0), p, 1, r * 0.7)
			dust.burst(roundi(r / 5.0), p, 2, r * 3.4, Palette.ramp(&"red"), 110.0)
			if r > 50.0:
				decals.crack(p, r * 0.7)
				effects.wave(p, r * 1.7, 5.0, 0.36)
				shaken.emit(3.2, 0.0)
		&"boom":
			_boom(p + Vector2(0, -e.lift * 0.1), 10.0 + e.lift, r * 0.82, &"fogon", e.lift == 0.0)
			dust.smoke(7, p, 6.0 + e.lift, r * 0.5, BOOM_SMOKE, 0.8, 34.0)
			shaken.emit(3.0 if e.lift else 4.4, 0.01)
		&"zap":
			effects.add(&"zap", 0.26, p).ramp = Palette.ramp(&"limite" if e.foe_side else &"centella")
			effects.ring(p, r, Color("fff7a9"), 4, 0.3)
			effects.lamp(p, 130, Color("ffdd3c"), 0.3)
			dust.burst(13, p, 3, 230, Palette.ramp(&"centella"), 130.0)
			decals.scorch(p, r * 0.35)
			shaken.emit(2.4, 0.0)
		&"chain":
			effects.add(&"chain", 0.17, p).to = e.to
			effects.star(e.to + Vector2(0, -15), 11, Palette.ramp(&"centella"), 1.0, 0.12)
		&"beam":
			effects.add(&"beam", 0.3, p, r).to = e.to
			dust.burst(12, e.to, 6, 200, Palette.ramp(&"red"), 80.0)
			decals.scorch(e.to, 9)
			shaken.emit(2.0, 0.0)
		&"slam":
			captions.say("¡PUM!", p + Vector2(0, -46), Color("e2c0ff"), 19, Vector2(0, -74))
			effects.star(p + Vector2(0, -14), 25, Palette.ramp(&"contrapeso"), 0.4, 0.2)
			dust.burst(12, p, 14, 230, Palette.ramp(&"contrapeso"), 60.0, away + PI, 1.8)
			dust.smoke(5, p, 8, 14)
			shaken.emit(3.6, 0.0)
		&"quake":
			effects.ring(p, r, Color("ecd4ff"), 6, 0.34)
			effects.wave(p, r * 1.5, 6.0, 0.4)
			dust.smoke(9, p, 1, r * 0.6)
			decals.crack(p, r * 0.7)
			shaken.emit(4.0, 0.0)
		&"shatter", &"ice":
			if e.kind == &"shatter":
				effects.ring(p, r, Color("d3f3ff"), 5, 0.34)
			dust.bits(10 if e.kind == &"ice" else 22, p, 14, 60.0 if e.kind == &"ice" else 200.0, 110.0, Palette.ramp(&"nevada"), 3.0, 380.0, 0.6)
			effects.lamp(p, 100, Color("7fd6ff"), 0.3)
		&"frost":
			for i: int in 16:
				dust.bits(1, p.lerp(e.to, i / 15.0) + Vector2(randf_range(-11.0, 11.0), randf_range(-6.0, 6.0)), 1, 8, 70, Palette.ramp(&"nevada"), 2.4, 260.0, 0.6)
		&"steam":
			effects.ring(p, r, Color.WHITE, 5, 0.34)
			effects.lamp(p, 120, Color("ffd9c0"), 0.35)
			dust.smoke(16, p, 10, r * 0.6, "ffffff d3f3ff ffc9b0", 0.7, 46.0)
			dust.burst(12, p, 14, 210, Palette.ramp(&"nevada"), 150.0)
			captions.shout("¡FSSS!", p + Vector2(0, -56), Color("e0663c"), 19)
			shaken.emit(3.0, 0.0)
		&"pull": effects.add(&"suck", 0.3, p, r)
		&"spike":
			var ramp: PackedColorArray = Palette.ramp(&"contrapeso") if e.foe_side else Palette.ramp(&"prisma") if run.guest and run.guest.mode == &"assist" else ramp_for("attack")
			_spike(p, r, ramp, randi() % 9)
			effects.lamp(p, r * 2.6, ramp[2], 0.3)
			dust.smoke(3, p, 1, r * 0.6)
			dust.bits(5, p, 8, 75, 110, ramp)
			shaken.emit(3.0 if r > 40.0 else 1.1, 0.0)
		&"spark": dust.burst(5, p, 13, 120, Palette.ramp(&"mint"), 40.0)


# ---------- aliados ----------

func _react_ally(e: Sim.Event) -> void:
	var p: Vector2 = e.pos
	match e.kind:
		&"assist":
			var ally: AllyData = GameData.catalog.ally(e.who.id)
			effects.add(&"pillar", 0.5, p, 0, ally.color if ally else GameData.catalog.hero(e.who.id).color)
			effects.ring(p, 70, Color.WHITE, 5, 0.5)
			dust.smoke(10, p, 2, 30)
			shaken.emit(3.0, 0.0)
		&"gale":
			effects.add(&"gale", 0.5, p, e.r).dir = e.dir
			for i: int in 26:
				var a: float = e.dir + randf_range(-0.55, 0.55)
				var u := Vector2(cos(a), sin(a) * Geo.FLAT)
				var m: Dust.Mote = dust.add(&"bit", p + u * randf() * 60.0, randf_range(4.0, 30.0), u * randf_range(260.0, 520.0), 0.0, 0.5)
				m.drag = 2.4
				m.ramp = Palette.ramp(&"viento")
			shaken.emit(2.6, 0.0)
		&"halo":
			effects.ring(p, e.r * 1.25, Color("fff0a3"), 7, 0.5)
			effects.add(&"pillar", 0.5, p, 0, Color("ffc23d"))
			dust.burst(20, p, 6, 170, Palette.ramp(&"centella"), 120.0)
			shaken.emit(2.0, 0.0)
		&"splat":
			decals.blot(p, e.r)
			var f: Effects.Fx = effects.add(&"splat", 0.42, p, e.r)
			f.to = e.to
			f.seed = randf() * 6.0
			dust.burst(16, p, 6, 190, Palette.hexes("4c4968 312e4a 1c1a30 f0552f 1c1a30"), 150.0)
			captions.shout("¡PLAS!", p + Vector2(0, -56), Color("5a4f9c"))
			shaken.emit(2.0, 0.0)
		&"stasis":
			flashed.emit(0.5, Color("fff0a3"))
			effects.rings(p, e.r * 1.4, e.r * 0.25, Palette.hexes("fff6e2 e8b04a 8a2747"), 3, 9, 2, 0.7, 0.07)
			captions.shout("¡ALTO!", Vector2(320, 150), Color("c9862a"), 30, true)
			shaken.emit(3.0, 0.0)


# ---------- la sala y los rivales ----------

func _react_scene(e: Sim.Event) -> void:
	var p: Vector2 = e.pos
	var gold: PackedColorArray = Palette.ramp(&"gold")
	match e.kind:
		&"collapse":
			dust.shatter(&"boss", 0, e.who.facing, p, 60, 0, 9)
			dust.confetti(60, p, 300)
			captions.shout("¡KABOOM!", p + Vector2(0, -90), Color("f0482f"), 34, true)
			_boom(p, 30, 88, &"gold")
			_boom(p + Vector2(-24, -4), 46, 54, &"fogon", false)
			_boom(p + Vector2(26, 4), 22, 58, &"red", false)
			effects.rings(p, 230, 50, gold, 3, 11, 3, 0.8, 0.08)
			effects.wave(p, 330, 14.0, 0.9)
			dust.coins(26, p)
			flashed.emit(1.0, Color.WHITE)
			shaken.emit(9.0, 0.09)
		&"break":
			captions.say(e.text if e.text else "¡ARMADURA ROTA!", p + Vector2(0, -54), Color("ffcf4a"), 17, Vector2(0, -40), 1.0)
			dust.burst(20, p, 18, 280, gold, 160.0, INF, 1.2, 0.6)
			effects.star(p + Vector2(0, -18), 32, gold, 0.0, 0.24)
			shaken.emit(3.6, 0.0)
		&"rage":
			var duel: bool = e.src == &"duel"
			paneled.emit(p + Vector2(0, -25), e.who)
			captions.say("¡EN SERIO!" if duel else "¡FASE 2!", p + Vector2(0, -66 if duel else -88), Color("ff8795"), 28, Vector2(0, -26), 1.4)
			effects.rings(p, 280, 40, Palette.ramp(&"red"), 4, 10, 2, 0.7, 0.09)
			effects.wave(p, 330, 10.0, 0.8)
			dust.burst(34, p, 30, 330, Palette.ramp(&"red"), 200.0, INF, 1.2, 0.8)
			decals.crack(p, 110)
			flashed.emit(0.42, Color("ff2d4a"))
			shaken.emit(9.0, 0.05)
		&"pickup", &"enter":
			effects.ring(p, 54, e.color, 5)
			effects.add(&"pillar", 0.5, p, 0, e.color)
			effects.lamp(p, 150, e.color, 0.5)
			dust.burst(20, p, 16, 210, [e.color, Color.WHITE], 180.0, INF, 1.2, 0.7)
		&"evade":
			captions.say("¡FALLO!", p + Vector2(0, -50), Color("c4cdf0"), 15, Vector2(0, -74))
			dust.smoke(4, p, 2, 12)
		&"block":
			var side: Vector2 = Vector2(cos(e.dir) * 17.0, sin(e.dir) * 9.0)
			if _block_said < clock:
				_block_said = clock + 1.1
				captions.say("BLOQUEO", p + Vector2(0, -64), Color("94d8ff"), 14, Vector2(0, -74))
			effects.star(p + side + Vector2(0, -18), 16, Palette.ramp(&"nevada"), e.dir, 0.12)
			dust.burst(6, p + side, 18, 190, Palette.ramp(&"nevada"), 60.0, e.dir, 1.4)
		&"guardbreak":
			_block_said = clock + 1.0
			captions.shout("¡GUARDIA ROTA!", p + Vector2(0, -72), Color("d98a2c"), 21, true)
			effects.star(p + Vector2(0, -18), 34, gold, 0.0, 0.24)
			dust.burst(18, p, 20, 270, Palette.ramp(&"nevada"), 160.0, INF, 1.2, 0.6)
			shaken.emit(4.0, 0.0)
		&"guardup": effects.ring(p, 26, Color("94d8ff"), 3, 0.3)
		&"blink":
			dust.smoke(11, p, 12, 26, VILLAIN_SMOKE, 0.5, 30.0)
			effects.ring(p, 24, Color("e23355"), 3, 0.24)
		&"rescue":
			captions.shout("¡A SALVO!", p + Vector2(0, -46), Color("1fae6b"), 21, true)
			effects.add(&"pillar", 0.5, p, 0, Color("7dffb0"))
			effects.ring(p, 46, Color("7dffb0"), 5)
			dust.confetti(12, p)
			dust.coins(5, p)
		&"late": captions.say("Evacuado", p + Vector2(0, -40), Color("c4cdf0"), 14, Vector2(0, -74))
		&"bubble": captions.bubble(e.who, e.text, e.time)
		&"yield":
			paneled.emit(p + Vector2(0, -20), run.guest)
			captions.shout("¡COMBATE!", p + Vector2(0, -78), Color("e08a12"), 32, true)
			cheered.emit(6.0)
			effects.rings(p, 200, 40, gold, 3, 10, 2, 0.7, 0.08)
			dust.confetti(70, Vector2(320, 120), 520)
			dust.smoke(10, p, 2, 30)
			shaken.emit(8.0, 0.06)
		&"ko":
			captions.shout("¡FUERA!", p + Vector2(0, -60), Color("c22f4a"), 28, true)
			cheered.emit(4.0)
			dust.smoke(12, p, 2, 30)
			shaken.emit(6.0, 0.04)
		&"door":
			for d: Sim.Door in run.doors:
				dust.smoke(5, Vector2(d.pos.x, 82), 2, 22)
			shaken.emit(1.8, 0.0)


## El Titán cae del cielo; los demás solo levantan polvo.
func landing(v: ActorView) -> void:
	var p: Vector2 = v.actor.pos
	if v.actor.kind != &"boss":
		dust.burst(9, p, 8, 130, Palette.ramp(&"fogon"), 90.0)
		dust.smoke(4, p, 1, 16)
		return
	effects.rings(p, 190, 40, Palette.hexes("ffffff ffc9b0 c9c7e6"), 3, 9, 2, 0.6, 0.06)
	dust.smoke(26, p, 2, 64)
	decals.crack(p, 100)
	shaken.emit(9.0, 0.05)


func footstep(v: ActorView) -> void:
	var a: Actor = v.actor
	if v.is_person():
		dust.smoke(2, a.pos + Vector2(-a.facing * 5.0, 0), 1, 7, "cfeeff 7fb8e8" if run.zone == 1 else Dust.SMOKE_TONES, 0.28, 0.0, 2.6)
	elif a.kind == &"brute":
		dust.smoke(4, a.pos, 1, 15)
		v.squash(3.0)
		shaken.emit(0.7, 0.0)
