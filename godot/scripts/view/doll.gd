class_name Doll
extends SubViewportContainer
## Muñeco animado para menús: usa el mismo dibujo que la arena.

enum Mood { IDLE, SHOW, WON, LOST }

const ACTOR_VIEW: PackedScene = preload("res://scenes/arena/actor_view.tscn")
const ALLY_MOVES: Dictionary[StringName, StringName] = {&"cometa": &"cast", &"farol": &"slam", &"tinta": &"heavy", &"tictac": &"power"}
const CONFETTI: Array[Color] = [Color("ffd034"), Color("19ffdc"), Color("ff5b74"), Color("c58bff")]

@export var foot := Vector2(0.5, 0.9)    ## Dónde pisa, de 0 a 1.
@export var place: Texture2D             ## Escenario del que se recorta el fondo. Opcional.
@export var place_at := Vector2.ZERO     ## Esquina del recorte.

var _mood: Mood = Mood.IDLE
var _stage := Run.new()                  ## Partida vacía: solo da contexto a la pose.
var _actor: Actor = null
var _view: ActorView = null
var _style: StringName = &""
var _time: float = randf() * 4.0
var _wait: float = 0.7
var _step: int = 0
var _effects := Effects.new()

@onready var _world: SubViewport = %World
@onready var _back: Node2D = %Back
@onready var _front: EffectLayer = %Front


func _ready() -> void:
	_back.draw.connect(_draw_back)
	_front.effects = _effects
	if place:
		var back: Sprite2D = %Place
		back.texture = place
		back.region_rect = Rect2(place_at, Vector2(_world.size))
		back.show()


func _exit_tree() -> void:
	_stage.dispose()


func show_hero(style: StringName, costume: StringName, mood: Mood = Mood.SHOW) -> void:
	_style = style
	_mood = mood
	_stage.style = style
	_stage.phase = &"won" if mood == Mood.WON else &"lost" if mood == Mood.LOST else &"playing"
	_mount(_stage.hero, GameData.catalog.style(style).hero, costume)


func show_ally(id: StringName) -> void:
	var mate := Mate.new(&"ally", id, Vector2.ZERO, 1)
	_wait = randf_range(1.0, 3.0)
	_mount(mate, id, &"")


func _mount(actor: Actor, skin: StringName, costume: StringName) -> void:
	if _view:
		_view.queue_free()
	_actor = actor
	_actor.pose = null
	_actor.facing = 1
	_step = 0
	_view = ACTOR_VIEW.instantiate()
	_world.add_child(_view)
	_world.move_child(_view, _back.get_index() + 1)
	_view.setup(actor, skin, costume)


func _process(delta: float) -> void:
	if not _view or not is_visible_in_tree():
		return
	var dt: float = minf(delta, 0.05)
	_time += dt
	_actor.pos = (Vector2(_world.size) * foot).round()
	_actor.advance_pose(dt)
	_wait -= dt
	if _wait <= 0.0:
		_act()
	if _mood == Mood.LOST:
		_actor.hurt_time = 0.05
	_view.sync(_stage, dt, _time)
	_effects.advance(dt)
	_front.hero_pos = _actor.pos
	_front.clock = _time
	_front.queue_redraw()
	_back.queue_redraw()


## Repite el combo de su estilo, con una pausa entre series.
func _act() -> void:
	_wait = 0.3
	if _actor is Mate:
		_wait = randf_range(2.4, 3.4)
		_actor.act(ALLY_MOVES[_actor.id], 0.6)
	elif _mood == Mood.SHOW:
		_step += 1
		var last: bool = _step % 3 == 0
		match _style:
			&"canon":
				_actor.act(&"shootB" if _step % 2 else &"shootA", 0.2)
				_effects.add(&"streak", 0.32, _actor.pos + Vector2(20, -17), 46, Palette.MINT)
				_wait = 0.22 if _step % 4 else 1.2
				return
			&"prisma":
				_actor.act(&"cast" if last else [&"jab", &"cross"][_step % 2], 0.42 if last else 0.28)
				if last:
					for i: int in 3:
						_effect(&"spike", 0.55, _actor.pos + Vector2(27 + i * 14, 1), 18, &"prisma").wait = i * 0.07
				else:
					_effect(&"lance", 0.2, _actor.pos, 46, &"prisma")
			_:
				_actor.act(&"heavy" if last else [&"jab", &"cross"][_step % 2], 0.42 if last else 0.28)
				var slash: Effects.Fx = _effect(&"slash", 0.28 if last else 0.2, _actor.pos, 48.0 if last else 40.0, &"mint")
				slash.half = 1.5 if last else 1.15
				slash.side = -1 if _step % 2 else 1
				slash.heavy = last
		if last:
			_wait = 1.5


func _effect(kind: StringName, life: float, at: Vector2, r: float, ramp: StringName) -> Effects.Fx:
	var f: Effects.Fx = _effects.add(kind, life, at, r)
	f.ramp = Palette.ramp(ramp)
	return f


func _draw_back() -> void:
	if not _view:
		return
	var at: Vector2 = _actor.pos
	if _mood == Mood.WON:
		for i: int in 14:
			var a: float = i / 14.0 * TAU + _time * 0.35
			Pix.poly(_back, [at + Vector2(0, -26), at + Vector2(0, -26) + Vector2.from_angle(a) * 160.0, at + Vector2(0, -26) + Vector2.from_angle(a + 0.2) * 160.0], Color("ffd03430") if i % 2 else Color("19ffdc2a"))
		for i: int in 22:
			var y: float = fmod(_time * (24 + i % 5 * 7) + i * 23.0, _world.size.y + 14.0) - 6.0
			Pix.box(_back, CONFETTI[i % 4], fmod(i * 37.0, _world.size.x) + sin(_time * 3.0 + i) * 4.0, y, 2, 3.0 if sin(_time * 9.0 + i) > 0.0 else 1.0)
	Pix.oval(_back, at, 15, Palette.SHADE, 0.38)
	if _actor is Hero:
		Pix.dashes(_back, at, 17, Color("ff5b74") if _mood == Mood.LOST else _view.tone(), 8, _time * 0.6, 1.0, 0.6)
