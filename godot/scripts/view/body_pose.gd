class_name BodyPose
extends RefCounted
## Postura de un personaje con brazos y piernas en un instante. Los pies están en
## (0, 0) y mira a la derecha.

var lean: float = 0.0
var stretch := Vector2.ONE
var lift: float = 0.0
var body := Vector2.ZERO
var head := Vector2.ZERO
var near := Vector2(-9, -13)       ## Mano que queda más cerca de la cámara.
var far := Vector2(11, -14)
var near_foot := Vector2(-4, 0)
var far_foot := Vector2(5, 0)
var near_glove: StringName = &"glove"
var far_glove: StringName = &"glove"
var elbow: float = 1.0
var blink: bool = false


## Calcula la postura. `v` guarda la inercia visual del personaje.
static func of(a: Actor, v: ActorView, time: float, cheering: bool) -> BodyPose:
	var p := BodyPose.new()
	var breath: float = sin(time * 3.2)
	p.body.y = roundf(breath * 0.6)
	p.near.y += breath
	p.far.y += breath * 0.8
	p.blink = fmod(time, 4.2) < 0.1
	if a.moving and a.dashing <= 0.0:
		p._run(v.stride * TAU)
	if a.dashing > 0.0 and not (a.pose and a.pose.id == &"lunge"):
		p._dash()
	elif a.pose:
		p._act(a, Pix.unit(a.pose.t / a.pose.dur))
	elif not a.moving:
		p._idle(v)
	var h: Hero = a as Hero
	if h and h.over:
		p.lean += 0.06
	if h and h.strain > 0.0 and not h.pose:
		p.body += Vector2(1.0, 3.0 + roundf(sin(time * 9.0)))
		p.head = Vector2(2, 2)
		p.lean += 0.14
	var mate: Mate = a as Mate
	if mate and mate.mode == &"kneel":
		p._set_feet(-9, 7)
		p.body = Vector2(0.0, 8.0 + roundf(sin(time * 6.0) * 0.7))
		p.head = Vector2(2, 2)
		p.near = Vector2(-8, -3)
		p.far = Vector2(8, -9)
		p.lean = 0.1
	var reel: float = maxf(a.hurt_time / 0.09, v.reel)
	if reel > 0.0:
		p.lean = -0.28 * reel
		p.head = Vector2(-3, 0)
		p.near = Vector2(-13, -20)
		p.far = Vector2(9, -23)
		p.body = Vector2(-2, 1)
	if cheering:
		var k: float = minf(1.0, v.cheer_time / 0.3)
		p.far = Vector2(lerpf(11, 9, k), lerpf(-14, -39 + breath, k))
		p.far_glove = &"glove_up"
		p.near = Vector2(-8, -13)
		p.lean = 0.0
	return p


func _set_feet(near_x: float, far_x: float) -> void:
	near_foot = Vector2(near_x, 0)
	far_foot = Vector2(far_x, 0)


## Carrera: el pie sigue una elipse y el cuerpo rebota en cada apoyo.
func _run(q: float) -> void:
	near_foot = Vector2(cos(q) * 9.0 + 1.0, minf(0.0, -sin(q) * 7.0))
	far_foot = Vector2(cos(q + PI) * 9.0 + 1.0, minf(0.0, -sin(q + PI) * 7.0))
	var bounce: float = absf(cos(q)) * 2.4
	body = Vector2(2.0, -roundf(bounce))
	head = Vector2(1.0, roundf(sin(q * 2.0 + 0.6) * 0.8))
	lean = 0.13
	near = Vector2(-3.0 - cos(q) * 9.0, -14.0 - maxf(0.0, -cos(q)) * 4.0 - bounce)
	far = Vector2(6.0 + cos(q) * 8.0, -14.0 - maxf(0.0, cos(q)) * 4.0 - bounce)


func _dash() -> void:
	lean = 0.42
	stretch = Vector2(1.16, 0.88)
	body = Vector2(3, 2)
	head = Vector2(3, 1)
	near = Vector2(-13, -13)
	far = Vector2(-4, -11)
	near_foot = Vector2(-15, -4)
	far_foot = Vector2(-9, -1)
	elbow = -1.0


func _idle(v: ActorView) -> void:
	if v.skid > 0.0:
		lean = -0.2 * v.skid
		_set_feet(-11, 12)
		body = Vector2(0.0, roundf(3.0 * v.skid))
		near = Vector2(-13, -17)
		far = Vector2(9, -20)
	elif v.still > 3.4:   # choca los puños si se aburre
		var q: float = fmod(v.still - 3.4, 4.2)
		if q >= 0.9:
			return
		var k: float = sin(minf(1.0, q / 0.3) * PI / 2.0) * (1.0 - (q - 0.7) / 0.2 if q > 0.7 else 1.0)
		var knock: float = 2.0 if q > 0.28 and q < 0.36 else 0.0
		near = Vector2(lerpf(-9, 6 + knock, k), lerpf(-13, -18, k))
		far = Vector2(lerpf(11, 13, k), lerpf(-14, -18, k))
		head = Vector2(1, 0)


## Recorre una lista de momentos y posiciones.
static func _track(times: PackedFloat64Array, spots: PackedVector2Array, t: float) -> Vector2:
	for i: int in range(1, times.size()):
		if t <= times[i]:
			return spots[i - 1].lerp(spots[i], Pix.ease_out(Pix.unit((t - times[i - 1]) / (times[i] - times[i - 1]))))
	return spots[-1]


func _act(a: Actor, t: float) -> void:
	var up: float = sin(a.pose.dir)
	var ahead: float = maxf(0.35, absf(cos(a.pose.dir)))
	var punch: Callable = func(reach: float, y: float = -18.0) -> Vector2: return Vector2(reach * ahead, y + up * reach * 0.62)
	var rest: float = 1.0 - t
	match a.pose.id:
		&"jab":
			far = _track([0.0, 0.16, 0.45, 1.0], [Vector2(2, -17), punch.call(27.0), punch.call(26.0), far], t)
			near = Vector2(-5, -18)
			body = Vector2(roundf(3.0 * rest), 1.0)
			head = Vector2(2, 0)
			lean = 0.16 * rest
			_set_feet(-9, 8)
		&"cross":
			near = _track([0.0, 0.18, 0.48, 1.0], [Vector2(-13, -17), punch.call(29.0), punch.call(28.0), near], t)
			far = Vector2(6, -21)
			body = Vector2(roundf(5.0 * rest), 1.0)
			head = Vector2(3, 1)
			lean = 0.24 * rest
			_set_feet(-11, 9)
		&"heavy":
			_heavy(t, up, ahead)
		&"lunge":
			near = _track([0.0, 0.1, 0.6, 1.0], [Vector2(2, -17), punch.call(28.0), punch.call(26.0), near], t)
			near_glove = &"glove_big" if t < 0.7 else &"glove"
			far = Vector2(-10, -16)
			lean = 0.4 * rest
			stretch = Vector2(1.0 + 0.2 * rest * rest, 1.0 - 0.1 * rest * rest)
			near_foot = Vector2(-15, -2)
			far_foot = Vector2(11, 0)
			head = Vector2(4, 1)
		&"shootA", &"shootB":
			var fist: Vector2 = punch.call(23.0)
			fist.x -= rest * rest * 5.0
			if a.pose.id == &"shootA":
				far = fist
				near = Vector2(-4, -16)
			else:
				near = fist
				far = Vector2(8, -20)
			lean += 0.05 - 0.1 * rest
			if not a.moving:
				_set_feet(-8, 7)
		&"cast":
			near = _track([0.0, 0.25, 0.7, 1.0], [Vector2(-10, -12), punch.call(26.0, -19.0), punch.call(24.0, -19.0), Vector2(8, -14)], t)
			near_glove = &"glove_big"
			far = near + Vector2(1, -5)
			lean = -0.12 if t < 0.25 else 0.2 * rest
			_set_feet(-11, 9)
		&"slam":
			_slam(t)
		&"wind":
			near = Vector2(-14.0, -20.0 - sin(a.pose.t * 40.0) * 0.8)
			near_glove = &"glove_big"
			far = Vector2(9, -19)
			lean = -0.16
			body = Vector2(-3, 2)
			head = Vector2(-1, 0)
			stretch = Vector2(1.05, 0.93)
			_set_feet(-12, 8)
		&"power":
			var k: float = Pix.ease_out(Pix.unit(t * 2.2))
			near = Vector2(-4, -8).lerp(Vector2(-15, -13), k)
			far = Vector2(4, -8).lerp(Vector2(17, -14), k)
			stretch = Vector2(1.12, 0.84) if k < 0.5 else Vector2(1.0, 1.05)
			head = Vector2(0, -1)
			_set_feet(-10, 10)
		&"ult":
			var rise: float = sin(Pix.unit(t / 0.9) * PI)
			lift = rise * 20.0
			near = Vector2(-13.0, -30.0 - rise * 5.0)
			far = Vector2(15.0, -31.0 - rise * 5.0)
			near_glove = &"glove_up"
			far_glove = &"glove_up"
			body = Vector2(0, -1)
			head = Vector2(-1, -1)
			near_foot = Vector2(-5, -1)
			far_foot = Vector2(4, -4)
			stretch.y = 1.06


## Se agacha y sube con un gancho gigante.
func _heavy(t: float, up: float, ahead: float) -> void:
	var wind: float = Pix.unit(1.0 - t / 0.14)
	var rise: float = sin(Pix.unit((t - 0.1) / 0.6) * PI)
	near = _track([0.0, 0.12, 0.32, 0.62, 1.0], [Vector2(-15, -6), Vector2(4, -5), Vector2(26.0 * ahead, -20.0 + up * 14.0), Vector2(19.0 * ahead, -36.0 + up * 6.0), Vector2(-9, -14)], t)
	near_glove = &"glove_big" if t < 0.8 else &"glove"
	far = Vector2(-7, -15)
	lift = rise * 7.0
	stretch = Vector2(1.0 + wind * 0.14 - rise * 0.06, 1.0 - wind * 0.2 + rise * 0.12)
	lean = 0.2 * (1.0 - t) + 0.06
	near_foot = Vector2(-10.0, 0.0 if wind > 0.0 else -3.0 * rise)
	far_foot = Vector2(7, 0)
	head = Vector2(2, -1)


func _slam(t: float) -> void:
	var drop: float = Pix.unit(t / 0.3)
	near = Vector2(lerpf(-4, 9, drop), lerpf(-36, -5, Pix.ease_in(drop)))
	far = Vector2(lerpf(9, 14, drop), lerpf(-34, -6, Pix.ease_in(drop)))
	near_glove = &"glove_big"
	_set_feet(-9, 9)
	if drop < 1.0:
		lift = sin(drop * PI) * 9.0
		stretch = Vector2(0.95, 1.08)
		body = Vector2(2, 0)
		head = Vector2(2, 0)
	else:
		stretch = Vector2(1.12 - t * 0.12, 0.84 + t * 0.16)
		body = Vector2(2, 3)
		head = Vector2(2, 2)
