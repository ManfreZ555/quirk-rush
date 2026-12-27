class_name Arena
extends Control
## La arena en pantalla. Lee una partida y la pinta; nunca cambia sus reglas.

signal crowd_cheered   ## El público celebra: la interfaz le pone sonido.
signal boss_landed

const ACTOR_VIEW: PackedScene = preload("res://scenes/arena/actor_view.tscn")
const GHOST_VIEW: PackedScene = preload("res://scenes/arena/ghost_view.tscn")
const GHOSTS: int = 40
const WAVES: int = 4   ## Ondas de choque a la vez.

## Ajustes que llegan desde las opciones.
var shake_scale: float = 1.0
var allow_flashes: bool = true
var costume: StringName = &"cenit"
## Resplandor, reflejos y ondas de choque. Apagado, el juego pide menos al equipo.
var rich: bool = true:
	set(value):
		rich = value
		if is_node_ready():
			_apply_rich()

var _run: Run = null
var _room: int = -1
var _scenery: Scenery = Scenery.of(0)
var _clock: float = 0.0
var _effects := Effects.new()
var _views: Dictionary[Actor, ActorView] = {}
var _pieces: Dictionary[RefCounted, SetPiece] = {}
var _ghosts: Array[GhostView] = []
var _ghost_wait: float = 0.0
var _shake: float = 0.0
var _shake_clock: float = 0.0   ## Tiempo real: la cámara vibra aunque la acción se congele.
var _zoom: float = 0.0
var _flash: float = 0.0
var _flash_color := Color.WHITE
var _dark: float = 0.0
var _storm: float = 0.0
var _storm_wait: float = 3.0
var _cheer: float = 0.0
var _ended: float = 0.0
var _panel_time: float = 0.0
var _panel_rest: float = 0.0
var _panel_foe: Actor = null

@onready var _field: Control = %Field
@onready var _backdrop: Sprite2D = %Backdrop
@onready var _screen: SubViewportContainer = %Screen
@onready var _bloom_view: SubViewport = %BloomView
@onready var _bloom_source: TextureRect = %BloomSource
@onready var _bloom: TextureRect = %Bloom
@onready var _ambience: Ambience = %Ambience
@onready var _decal_view: SubViewport = %DecalView
@onready var _decals: Decals = %Decals
@onready var _decal_sprite: Sprite2D = %DecalSprite
@onready var _floor: FloorLayer = %Floor
@onready var _floor_fx: EffectLayer = %FloorFx
@onready var _lamp_view: SubViewport = %LampView
@onready var _shade: Sprite2D = %Shade
@onready var _lights: Lights = %Lights
@onready var _stasis: Veil = %Stasis
@onready var _panel: Veil = %Panel
@onready var _mirror: Mirror = %Mirror
@onready var _shadows: ShadowLayer = %Shadows
@onready var _trail: Node2D = %Trail
@onready var _actors: Node2D = %Actors
@onready var _shots: ShotLayer = %Shots
@onready var _over_fx: EffectLayer = %OverFx
@onready var _dust: Dust = %Dust
@onready var _captions: Captions = %Captions
@onready var _lost: Veil = %Lost
@onready var _flash_veil: Veil = %Flash
@onready var _curtain: Veil = %Curtain
@onready var _spectacle: Spectacle = %Spectacle


func _ready() -> void:
	_decal_sprite.texture = _decal_view.get_texture()
	_shade.texture = _lamp_view.get_texture()
	_bloom_source.texture = %World.get_texture()
	_bloom.texture = _bloom_view.get_texture()
	_apply_rich()
	_floor_fx.effects = _effects
	_over_fx.effects = _effects
	_spectacle.effects = _effects
	_spectacle.views = _views
	_captions.views = _views
	_shadows.views = _views
	_dust.chunk_settled.connect(_decals.chunk)
	_spectacle.shaken.connect(_kick)
	_spectacle.flashed.connect(_on_flashed)
	_spectacle.paneled.connect(_on_paneled)
	_spectacle.cheered.connect(_on_cheered)
	for i: int in GHOSTS:
		var ghost: GhostView = GHOST_VIEW.instantiate()
		_trail.add_child(ghost)
		_ghosts.append(ghost)


## Empieza a mostrar otra partida.
func open(run: Run) -> void:
	for a: Actor in _views:
		_views[a].queue_free()
	_views.clear()
	_run = run
	_room = -1
	_ended = 0.0
	_spectacle.run = run
	_captions.run = run
	_floor.run = run
	_shots.run = run
	_shadows.run = run


func set_limit_key(text: String) -> void:
	_captions.over_key = text


## Dibuja un fotograma. `events` son los avisos de las reglas desde el anterior.
func sync(events: Array[Sim.Event], real_dt: float) -> void:
	if not _run:
		return
	var stopped: bool = _run.freeze > 0.0
	var dt: float = real_dt * (0.18 if stopped else 0.55 if _run.slow > 0.0 else 1.0)
	if _room != _run.room:
		_enter_room()
	_clock += dt
	_spectacle.clock = _clock
	_sync_views(dt)
	for e: Sim.Event in events:
		_spectacle.react(e)
	_update_camera(real_dt)
	_update_ambience(dt, real_dt)
	_update_scenery(dt)
	_update_trail(dt, stopped)
	_auras(dt)
	_light(dt)
	_effects.advance(dt)
	_dust.advance(dt, _clock, _run.hero.pos)
	_captions.advance(dt, real_dt, _clock)
	_paint_layers()
	_paint_veils(real_dt)


func _enter_room() -> void:
	_room = _run.room
	_scenery = Scenery.of(_run.zone)
	_backdrop.texture = _scenery.backdrop
	var ink: ShaderMaterial = _backdrop.material as ShaderMaterial
	ink.set_shader_parameter(&"ripple", _scenery.ripple)
	ink.set_shader_parameter(&"pulse", _scenery.pulse)
	_storm = 0.0
	_ambience.zone = _run.zone
	_effects.clear()
	_captions.clear()
	_dust.clear()
	_decals.clear()
	_cheer = 0.0


# ---------- personajes y objetos ----------

func _cast() -> Array[Actor]:
	var cast: Array[Actor] = [_run.hero]
	cast.append_array(_run.enemies)
	for extra: Actor in [_run.corpse, _run.guest, _run.helper]:
		if extra:
			cast.append(extra)
	return cast


func _sync_views(dt: float) -> void:
	var cast: Array[Actor] = _cast()
	if _run.guest and not _views.has(_run.guest):   # el rival rendido se queda como invitado
		for a: Actor in _views:
			if a.kind == &"rival" and not cast.has(a):
				var v: ActorView = _views[a]
				_views.erase(a)
				v.adopt(_run.guest)
				_views[_run.guest] = v
				break
	for a: Actor in _views.keys():
		if not cast.has(a):
			_views[a].queue_free()
			_views.erase(a)
	for a: Actor in cast:
		if not _views.has(a):
			var v: ActorView = ACTOR_VIEW.instantiate()
			_actors.add_child(v)
			v.setup(a, _run.hero_id, costume)
			v.stepped.connect(_spectacle.footstep)
			v.landed.connect(_on_landed)
			_views[a] = v
		_views[a].sync(_run, dt, _clock)
	_sync_pieces(dt)


func _sync_pieces(dt: float) -> void:
	var things: Array[RefCounted] = []
	things.append_array(_run.props)
	things.append_array(_run.civils)
	if _run.pickup:
		things.append(_run.pickup)
	for t: RefCounted in _pieces.keys():
		if not things.has(t):
			_pieces[t].queue_free()
			_pieces.erase(t)
	for t: RefCounted in things:
		if not _pieces.has(t):
			var piece := SetPiece.new()
			piece.prop = t as Sim.Prop
			piece.civil = t as Sim.Civil
			piece.pickup = t as Sim.Pickup
			_actors.add_child(piece)
			_pieces[t] = piece
		_pieces[t].sync(_clock, dt)


func _update_trail(dt: float, stopped: bool) -> void:
	for g: GhostView in _ghosts:
		g.advance(dt)
	if stopped or dt <= 0.0:
		return
	var h: Hero = _run.hero
	_ghost_wait -= dt
	if (h.dashing > 0.0 or (h.over and h.moving)) and _ghost_wait <= 0.0:
		_ghost_wait = 0.022 if h.dashing > 0.0 else 0.07
		_leave_ghost(h, Palette.ramp(&"limite")[2 + randi() % 2] if h.over else _spectacle.ramp_for("dash")[2], 0.0)
	for e: Foe in _run.enemies:
		if e.dashing > 0.0 and (e.kind == &"rival" or e.kind == &"sombra"):
			_leave_ghost(e, Color("e23355") if e.kind == &"sombra" else Palette.MINT if e.id == &"rush" else Color("ff8be0"), 0.06)


func _leave_ghost(a: Actor, color: Color, age: float) -> void:
	for g: GhostView in _ghosts:
		if g.is_free():
			g.copy(_views[a], color, age)
			return


## Chispas, brasas y gotas que sueltan los personajes según su estado.
func _auras(dt: float) -> void:
	if dt <= 0.0:
		return
	var rate: float = dt * 60.0
	var h: Hero = _run.hero
	var limit: PackedColorArray = Palette.ramp(&"limite")
	if h.over and randf() < 0.5 * rate:
		_dust.rising(h.pos + Vector2(randf_range(-13.0, 13.0), 1), randf() * 12.0, randf_range(90.0, 170.0), 0.35, limit[randi() % 3])
	if h.strain > 0.0 and randf() < dt * 14.0:
		_dust.smoke(1, h.pos, 34, 8)
	if h.charge >= 100.0 and randf() < 0.22 * rate:
		_dust.rising(h.pos + Vector2(randf_range(-12.0, 12.0), 1), randf() * 30.0, 70, 0.3, Palette.ramp(&"gold")[randi() % 3])
	for a: Actor in _views:
		var spot: Vector2 = a.pos + Vector2(randf_range(-0.9, 0.9) * a.radius, 1)
		if a.burn_t > 0.0 and randf() < 0.3 * rate:
			_dust.ember(spot, randf() * a.radius * 1.6, 46, 0.45)
		if a.inked > 0.0 and randf() < 0.16 * rate:
			_dust.bits(1, spot, 20, 4, -10, Palette.ramp(&"tinta"), 2.0, 160.0)
		if a.chill > 0.0 and randf() < 0.07 * rate:
			_dust.bits(1, spot, 26, 4, -4, Palette.ramp(&"nevada"), 1.6, 40.0, 0.7)
		if a.kind == &"bomb" and randf() < dt * 26.0:
			_dust.ember(a.pos + Vector2(2.0 * a.facing, 0), 20, 26, 0.35)
	for f: Sim.Fire in _run.fires:
		if randf() < dt * 22.0:
			_dust.ember(f.pos + Vector2(randf_range(-0.75, 0.75), randf_range(-0.4, 0.4)) * f.r, 2, randf_range(42.0, 72.0), randf_range(0.5, 0.8))
	if _run.halo and randf() < 0.5 * rate:
		_dust.ember(_run.halo.pos + Vector2(randf_range(-0.75, 0.75), randf_range(-0.45, 0.45)) * _run.halo.r, 2, 30, 0.8)


# ---------- ambiente, luz y cámara ----------

func _update_ambience(dt: float, real_dt: float) -> void:
	_cheer = maxf(0.0, _cheer - real_dt)
	_ambience.clock = _clock
	_ambience.cheering = _cheer > 0.0
	_ambience.queue_redraw()
	match _run.zone:
		3:
			if randf() < dt * (40.0 if _cheer > 0.0 else 7.0):
				var m: Dust.Mote = _dust.add(&"confetti", Vector2(randf() * 640.0, 70.0 + randf() * 240.0), 90, Vector2(8, 0), -34, 2.6)
				m.color = Dust.CONFETTI[randi() % 4]
		1:
			if randf() < dt * 34.0:
				_effects.ring(Vector2(randf_range(40.0, 600.0), randf_range(95.0, 300.0)), 7, Color("9fd8ff88"), 1.6, 0.38)
		_:
			var summit: bool = _run.zone == 2
			if randf() < dt * (13.0 if summit else 6.0):
				_dust.ember(Vector2(randf() * 640.0, randf_range(60.0, 350.0) if summit else randf_range(76.0, 106.0)), 0, randf_range(16.0, 36.0), randf_range(1.6, 3.0), randf_range(8.0, 22.0), true)


## Fondo vivo, rayos, reflejos y ondas de choque.
func _update_scenery(dt: float) -> void:
	_storm = maxf(0.0, _storm - dt * 2.6)
	if _run.zone == 2:
		_storm_wait -= dt
		if _storm_wait <= 0.0:
			_storm_wait = randf_range(4.5, 9.5)
			_storm = 1.0 if allow_flashes else 0.25
	_ambience.storm = _storm
	var ink: ShaderMaterial = _backdrop.material as ShaderMaterial
	ink.set_shader_parameter(&"clock", _clock)
	ink.set_shader_parameter(&"storm", _storm * _storm)
	ink.set_shader_parameter(&"blink", _scenery.blink if allow_flashes else 0.0)
	if not rich:
		return
	_mirror.sync(_views, _scenery, _clock)
	var waves := PackedVector4Array()
	for f: Effects.Fx in _effects.list:
		if f.kind == &"wave" and waves.size() < WAVES:
			var k: float = f.progress()
			waves.append(Vector4(f.pos.x, f.pos.y, f.r * Pix.ease_out(k), f.width * (1.0 - k) * shake_scale))
	var glass: ShaderMaterial = _screen.material as ShaderMaterial
	glass.set_shader_parameter(&"wave_count", waves.size())
	if not waves.is_empty():
		waves.resize(WAVES)
		glass.set_shader_parameter(&"waves", waves)
	glass.set_shader_parameter(&"split", clampf((_shake - 3.0) * 0.3, 0.0, 1.6))
	_bloom.self_modulate.a = 0.7 * (1.0 - minf(0.7, _flash))


func _apply_rich() -> void:
	_bloom.visible = rich
	_bloom_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if rich else SubViewport.UPDATE_DISABLED
	_mirror.visible = false
	var glass: ShaderMaterial = _screen.material as ShaderMaterial
	glass.set_shader_parameter(&"wave_count", 0)
	glass.set_shader_parameter(&"split", 0.0)


func _light(dt: float) -> void:
	var h: Hero = _run.hero
	var up := Vector2(0, -6)
	_lights.start_frame()
	for b: Scenery.Bulb in _scenery.bulbs:
		_lights.add(b.pos, b.r, b.color, 0.44 + (0.22 * sin(_clock * b.beat + b.pos.x) if b.beat else 0.0))
	_lights.add(h.pos + up, 150 if h.charge >= 100.0 else 118, Color("7dffe0") if h.over else Palette.GOLD if h.charge >= 100.0 else _views[h].tone(), 0.95)
	if h.over:
		_lights.add(h.pos + up, randf_range(190.0, 220.0), Color("19a9ff"), 0.7)
	for e: Foe in _run.enemies:
		_lights.add(e.pos + up, 150 if e.kind == &"boss" else 62, Color("7fd6ff") if e.frozen > 0.0 else Color("ff7f3f") if e.burn_t > 0.0 else Color("c58bff") if e.elite else Palette.RED, 0.7)
		if e.raged and e.kind == &"boss" and e.frozen <= 0.0:
			_lights.add(e.pos + Vector2(0, -34), 104, Color("ff8a3c"), 0.5 + 0.14 * sin(_clock * 11.4))
	for c: Sim.Civil in _run.civils:
		if c.state != &"gone":
			_lights.add(c.pos + up, 74, Color("7dffb0"), 0.7)
	if _run.helper:
		_lights.add(_run.helper.pos + Vector2(0, -14), 105, GameData.catalog.ally(_run.helper.id).color, 0.85)
	for s: Sim.Shot in _run.shots:
		var big: bool = s.kind == &"special"
		_lights.add(s.pos, 96 if big else 46, Palette.RED if s.kind == &"enemy" else _spectacle.ramp_for("special" if big else "attack")[2], 0.85)
	if _run.pickup:
		_lights.add(_run.pickup.pos + Vector2(0, -8), 110, GameData.reward_color(_run.pickup.reward), 0.9)
	for p: Sim.Prop in _run.props:
		if p.kind == &"pillar":
			_lights.add(p.pos, 44, Color(0, 0, 0, 0), 0.4)
		elif p.fuse > 0.0:
			_lights.add(p.pos, 100, Color("ffb03a"), 0.8)
	for f: Sim.Fire in _run.fires:
		_lights.add(f.pos, 70, Color("ff7f3f"), minf(1.0, f.t * 2.0) * randf_range(0.8, 1.0))
	if _run.halo:
		_lights.add(_run.halo.pos, _run.halo.r * 2.1, Color("ffc23d"), minf(1.0, _run.halo.t * 2.0))
	for d: Sim.Door in _run.doors:
		_lights.add(Vector2(d.pos.x, 96), 92, GameData.reward_color(d.reward), 0.8 * Pix.unit(d.age / 0.4))
	for t: Sim.Tell in _run.tells:
		if t.kind != &"line":
			_lights.add(t.pos, t.r * 1.6, Color("ffb03a") if t.kind == &"bolt" else Palette.RED, 0.25 + t.progress * 0.4)
	for f: Effects.Fx in _effects.list:
		if f.kind == &"lamp":
			_lights.add(f.pos, f.r, f.color, 1.0 - f.progress())
	_lights.finish_frame()
	var dark: float = _scenery.darkness - _storm * 0.12
	if h.pose and h.pose.id == &"ult":
		dark += 0.34
	if _run.enemies.any(func(e: Foe) -> bool: return e.raged):
		dark += 0.08
	_dark += (dark - _dark) * minf(1.0, dt * 7.0)
	(_shade.material as ShaderMaterial).set_shader_parameter(&"amount", _dark)


func _kick(power: float, zoom: float) -> void:
	_shake = minf(9.0, maxf(_shake, power * shake_scale))
	_zoom = maxf(_zoom, zoom * shake_scale)


func _update_camera(dt: float) -> void:
	_shake_clock += dt
	_shake *= exp(-dt * 11.0)
	_zoom *= exp(-dt * 6.0)
	if _shake < 0.12:
		_shake = 0.0
	if _zoom < 0.002:
		_zoom = 0.0
	_field.pivot_offset = _field.size / 2.0
	_field.position = Vector2(sin(_shake_clock * 71.0), cos(_shake_clock * 93.0) * 0.8) * _shake * 2.0
	_field.scale = Vector2.ONE * (1.0 + _zoom + _shake * 0.0075)


# ---------- capas y velos ----------

func _paint_layers() -> void:
	for layer: Node2D in [_floor, _floor_fx, _shadows, _shots, _over_fx]:
		layer.queue_redraw()
	_floor.clock = _clock
	_floor_fx.clock = _clock
	_over_fx.clock = _clock
	_floor_fx.hero_pos = _run.hero.pos
	_over_fx.hero_pos = _run.hero.pos
	_shadows.clock = _clock
	_shadows.glints = _run.zone == 1 and not rich
	_shots.clock = _clock
	_shots.attack_ramp = _spectacle.ramp_for("attack")
	_shots.special_ramp = _spectacle.ramp_for("special")


func _paint_veils(dt: float) -> void:
	_stasis.fade = _run.stasis
	_stasis.refresh()
	_flash = maxf(0.0, _flash - dt * 3.4)
	_flash_veil.tint = Color(_flash_color, minf(0.75, _flash * (0.7 if allow_flashes else 0.2)))
	_flash_veil.refresh()
	_curtain.fade = _run.fade
	_curtain.leaving = _run.stage == &"exit"
	var gate: Sim.Door = _run.next_door if _curtain.leaving else _run.door
	_curtain.tint = GameData.reward_color(gate.reward) if gate and gate.reward else Palette.MINT
	_curtain.refresh()
	var lost: bool = _run.phase == &"lost"
	_ended = _ended + dt if lost else 0.0
	_lost.tint = Color("12041c", Pix.unit(_ended / 1.2) * 0.7)
	_lost.refresh()
	_views[_run.hero].z_index = 2 if lost else 0   # solo quien cae queda por encima del velo
	_update_panel(dt)


## Viñeta de impacto: papel blanco, tinta negra y el golpeado en rojo.
func _update_panel(dt: float) -> void:
	_panel_rest -= dt
	var on: bool = _panel_time > 0.0
	_panel_time -= dt
	_panel.tint = Color.WHITE if on else Color(0, 0, 0, 0)
	_panel.z_index = 3
	_panel.refresh()
	for a: Actor in _views:
		var v: ActorView = _views[a]
		v.set_silhouette((Color("e2314f") if a == _panel_foe else Palette.INK) if on else Color(0, 0, 0, 0))
		if on:
			v.z_index = 4


func _on_paneled(at: Vector2, who: Actor) -> void:
	if not allow_flashes or _panel_rest > 0.0:
		return
	_panel_rest = 1.5
	_panel_time = 0.085
	_panel_foe = who
	_panel.focus = at
	_panel.pattern = randi() % 3


func _on_flashed(power: float, color: Color) -> void:
	_flash = maxf(_flash, power)
	_flash_color = color


func _on_cheered(seconds: float) -> void:
	_cheer = seconds
	crowd_cheered.emit()


func _on_landed(v: ActorView) -> void:
	_spectacle.landing(v)
	if v.actor.kind == &"boss":
		boss_landed.emit()
