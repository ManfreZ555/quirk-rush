class_name ActorView
extends Node2D
## Pone en pantalla a un personaje de las reglas: inercia, estirado, contorno y tela.

signal stepped(view: ActorView)   ## Un pie toca el suelo.
signal landed(view: ActorView)    ## Termina de aparecer.

var actor: Actor
var age: float = 0.0
var skid: float = 0.0
var still: float = 0.0
var stride: float = 0.0
var reel: float = 0.0
var flash: float = 0.0
var tilt: float = 0.0
var cheer_time: float = 0.0
var height: float = 0.0           ## Altura sobre el suelo.
var width: float = 1.0
var shown_hp: float = -1.0        ## Barra que baja con retraso.

var _speed := Vector2.ZERO
var _last := Vector2.ZERO
var _squash: float = 0.0
var _squash_speed: float = 0.0
var _beat: int = 0
var _has_landed: bool = false
var _rigged: bool = false
var _scarf: Scarf = null

@onready var _cloth: Node2D = %Cloth
@onready var _body: CanvasGroup = %Body
@onready var _rig: Rig = %Rig


func _ready() -> void:
	_cloth.draw.connect(_draw_cloth)


func setup(p_actor: Actor, hero_skin: StringName = &"rush", costume: StringName = &"cenit") -> void:
	actor = p_actor
	_rigged = Wardrobe.RIGGED.has(actor.kind)
	_last = actor.pos
	_rig.actor = actor
	if not _rigged:
		return
	_rig.skin = hero_skin if actor.kind == &"hero" else actor.id if actor.id else actor.kind
	_rig.suit = Wardrobe.suit_for(_rig.skin, costume if actor.kind == &"hero" else &"")
	if Wardrobe.skin(_rig.skin).has_tail:
		_scarf = Wardrobe.make_scarf(_rig.skin, costume if actor.kind == &"hero" else &"")


## El rival que se rinde pasa a ser un invitado: conserva su dibujo.
func adopt(p_actor: Actor) -> void:
	actor = p_actor
	_rig.actor = p_actor


func tone() -> Color:
	return Wardrobe.tone(_rig.suit)


func is_person() -> bool:
	return _rigged


## Aplasta al personaje; un muelle lo devuelve a su forma.
func squash(force: float) -> void:
	_squash_speed += force


func struck(lean: float, force: float) -> void:
	flash = 1.0
	tilt = lean
	squash(force)


func copy_rig(to: Rig) -> void:
	to.actor = actor
	to.pose = _rig.pose
	to.skin = _rig.skin
	to.suit = _rig.suit
	to.variant = _rig.variant
	to.time = _rig.time
	to.transform = _rig.transform
	to.queue_redraw()


func set_silhouette(color: Color) -> void:
	_body.set_instance_shader_parameter(&"solid", color)
	_cloth.visible = color.a == 0.0


func sync(run: Run, dt: float, time: float) -> void:
	var stopped: bool = dt <= 0.0 or run.freeze > 0.0
	_track_motion(0.0 if stopped else dt)
	_rig.time = 0.0 if actor.frozen > 0.0 else time
	_rig.walking = actor.moving and actor.frozen <= 0.0
	_rig.charge = actor.attack
	_rig.variant = _variant(time)
	var o := Transforms.new()
	if _rigged:
		_pose_person(run, dt, time, o)
	else:
		_pose_robot(time, o)
	if actor is Foe:
		_pose_foe(run, time, o)
	elif actor is Hero and run.phase == &"lost":
		var k: float = Pix.unit(cheer_time / 0.5)
		o.lean = -actor.facing * k * 0.8
		o.scale *= Vector2(1.0 + k * 0.22, 1.0 - k * 0.5)
		height = sin(k * PI) * 12.0
	o.scale *= Vector2(1.0 + _squash * 0.6, 1.0 - _squash)
	width = o.scale.x
	var shake: float = roundf(randf_range(-1.0, 1.0) * o.shake) if not stopped else 0.0
	position = actor.pos.round()
	_rig.transform = Transform2D(Vector2(o.scale.x * actor.facing, 0.0), Vector2(-o.lean, o.scale.y), Vector2(shake, -roundf(height)))
	_paint(run, time, o.tell)
	_rig.queue_redraw()
	if _scarf and dt > 0.0:
		var s: Wardrobe.Look = Wardrobe.skin(_rig.skin)
		var hang: float = (s.tail_up - _rig.pose.body.y) * o.scale.y
		_scarf.update(position + Vector2(o.lean * s.tail_up + (3.0 - s.tail_back) * actor.facing, -height - hang), actor.facing, _speed.x, minf(0.05, dt), time)
		_cloth.queue_redraw()


## Qué hoja de colores le toca. En la segunda fase, las grietas del Titán laten.
func _variant(time: float) -> String:
	if actor.frozen > 0.0:
		return "_ice"
	if actor.raged and actor.kind == &"boss":
		return "_furia_b" if fmod(time, 0.55) < 0.2 else "_furia"
	return "_elite" if actor.elite else ""


class Transforms:
	var scale := Vector2.ONE
	var lean: float = 0.0
	var shake: float = 0.0
	var tell: float = 0.0


func _track_motion(dt: float) -> void:
	if dt <= 0.0:
		return
	if actor.jumped:
		actor.jumped = false
		_last = actor.pos
		_speed = Vector2.ZERO
	age += dt
	skid = 1.0 if actor.dashing > 0.0 else maxf(0.0, skid - dt * 5.0)
	still = 0.0 if actor.moving or actor.pose or actor.dashing > 0.0 or actor.stun > 0.0 else still + dt
	flash = maxf(0.0, flash - dt * 9.0)
	reel = maxf(0.0, reel - dt * 4.0)
	tilt *= exp(-dt * 9.0)
	var v: Vector2 = (actor.pos - _last) / dt
	_last = actor.pos
	_speed = _speed.lerp(v, minf(1.0, dt * 14.0))
	var sub: float = minf(dt, 0.033)
	_squash_speed += (-_squash * 520.0 - _squash_speed * 17.0) * sub
	_squash = clampf(_squash + _squash_speed * sub, -0.4, 0.42)
	if actor.frozen > 0.0:
		return
	var pace: float = Vector2(v.x, v.y / Geo.FLAT).length()
	if pace < 900.0:
		var back: bool = _rigged and signf(v.x) == -actor.facing and absf(v.x) > 30.0
		stride += pace * dt / (52.0 if _rigged else 44.0 if actor.kind == &"brute" else 60.0) * (-1.0 if back else 1.0)
	var beat: int = floori(stride * 2.0)
	if actor.moving and beat != _beat:
		_beat = beat
		stepped.emit(self)


func _pose_person(run: Run, dt: float, time: float, o: Transforms) -> void:
	var is_hero: bool = actor is Hero
	var victory: bool = is_hero and (run.phase == &"won" or (run.stage == &"finale" and run.stage_time > 2.3))
	cheer_time = cheer_time + dt if victory or (is_hero and run.phase == &"lost") else 0.0
	var p: BodyPose = BodyPose.of(actor, self, time, victory)
	_rig.pose = p
	o.scale = p.stretch
	o.scale.x *= Wardrobe.skin(_rig.skin).bulk
	o.lean = p.lean * actor.facing
	height = p.lift


func _pose_robot(time: float, o: Transforms) -> void:
	var kind: StringName = actor.kind
	o.lean = _speed.x * (0.0022 if kind == &"drone" or kind == &"bomb" else 0.0007)
	if _rig.walking and (kind == &"brute" or kind == &"gunner"):
		o.lean += sin(stride * TAU) * (0.09 if kind == &"brute" else 0.05)
	height = 2.0 + sin(time * 4.0 + actor.pos.x) * 1.6 if kind == &"drone" else 0.0
	if actor.attack > 0.55:
		o.scale.y *= 1.07
		o.lean += actor.facing * 0.1


func _pose_foe(run: Run, time: float, o: Transforms) -> void:
	var e: Foe = actor as Foe
	o.lean += tilt
	if e.rush > 0.0 and not _rigged:
		o.lean = cos(e.direction) * 0.34
		o.scale.x *= 1.08
	for t: Sim.Tell in run.tells:   # se encoge y tiembla mientras prepara el golpe
		if t.owner == e:
			o.tell = t.progress
			o.shake = t.progress * 1.8
			o.scale *= Vector2(1.0 + t.progress * 0.09, 1.0 - t.progress * 0.11 + (0.08 if t.progress > 0.85 else 0.0))
			break
	if e.stun > 0.0:
		o.lean += sin(time * 13.0) * 0.1
	var drop: float = Pix.unit(age / (0.52 if e.kind == &"boss" else 0.24))
	if drop < 1.0:
		if e.kind == &"boss":
			height = (1.0 - Pix.ease_in(drop)) * 290.0
		else:
			o.scale *= Vector2(0.3 + drop * 0.7, 1.0 + (1.0 - drop) * 0.9)
			flash = maxf(flash, 1.0 - drop * 0.4)
	elif not _has_landed:
		_has_landed = true
		squash(15.0 if e.kind == &"boss" else 7.0)
		landed.emit(self)
	if run.corpse == e:
		o.shake = 2.6
		o.scale.y *= 1.0 - Pix.unit(run.stage_time / 2.1) * 0.16
		if int(time * 16.0) % 3 == 0:
			flash = 0.8


## Contorno y baños de color según el estado.
func _paint(run: Run, time: float, tell: float) -> void:
	var wash := Color(0, 0, 0, 0)
	if actor.frozen <= 0.0 and actor.chill > 0.0:
		wash = wash.blend(Color("4aa8ee", 0.38))
	if actor.frozen <= 0.0 and actor.inked > 0.0:
		wash = wash.blend(Color("17132e", 0.5))
	if actor.burn_t > 0.0:
		wash = wash.blend(Color("ff7f3f", 0.2 + sin(time * 26.0) * 0.1))
	if actor.raged and actor.kind == &"rival":   # el Titán ya tiene sus grietas
		wash = wash.blend(Color("ff2d4a", 0.13 + sin(time * 9.0) * 0.08))
	if flash > 0.0:
		wash = wash.blend(Color(Palette.PAPER, minf(1.0, flash)))
	_body.set_instance_shader_parameter(&"wash", wash)
	_body.set_instance_shader_parameter(&"edge", _edge(time, tell))
	var h: Hero = actor as Hero
	var blinking: bool = h and h.invuln > 0.0 and h.dashing <= 0.0 and run.stage == &"fight" and int(h.invuln * 18.0) % 2 == 1
	_body.self_modulate.a = 0.55 if blinking else 1.0


func _edge(time: float, tell: float) -> Color:
	var h: Hero = actor as Hero
	if h:
		if h.over:
			return Color.WHITE if int(time * 20.0) % 2 else Color("7dffe0")
		if h.charge >= 100.0:
			return Color("ffd034bf")
		return Color("576099") if h.strain > 0.0 else Color(tone(), 0.5)
	if actor.frozen > 0.0:
		return Color(0, 0, 0, 0)
	if tell > 0.12:
		return Color.WHITE if tell > 0.8 and int(time * 24.0) % 2 else Palette.RED
	if actor.elite:
		return Color("c58bff") if sin(time * 5.0) > 0.0 else Color("7a45c9")
	if actor.raged:
		return Color("ff8be0") if actor.kind == &"rival" and sin(time * 9.0) <= 0.0 else Color("ff5b50")
	return Color("0a0823") if actor.kind == &"ally" else Color(0, 0, 0, 0)


func _draw_cloth() -> void:
	if _scarf:
		_scarf.draw(_cloth, position)
