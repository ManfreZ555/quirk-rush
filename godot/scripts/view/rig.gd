class_name Rig
extends Node2D
## Dibuja un personaje pieza a pieza, con los pies en (0, 0) y mirando a la derecha.

var actor: Actor
var pose: BodyPose = null       ## Solo los personajes con brazos y piernas.
var skin: StringName
var suit: StringName = &"cenit"
var variant: String = ""        ## "", "_elite", "_ice" o, en el Titán, "_furia"
var time: float = 0.0
var charge: float = 0.0         ## Cuánto dura aún el gesto de ataque de un robot.
var walking: bool = false

var _sheet: Texture2D


func _draw() -> void:
	if not actor:
		return
	_sheet = Palette.suit_sheet(suit, variant)
	if pose:
		_draw_person()
		return
	match actor.kind:
		&"drone": _draw_drone()
		&"gunner": _draw_gunner()
		&"brute": _draw_brute()
		&"boss": _draw_boss()
		&"bomb": _draw_bomb()
		&"laser": _draw_laser()


func _put(part: StringName, x: float, y: float, flip: bool = false) -> void:
	var region: Rect2 = Atlas.PARTS[part]
	var w: float = region.size.x
	var at := Vector2(roundf(x) - (w if flip else 0.0), roundf(y))
	draw_texture_rect_region(_sheet, Rect2(at, Vector2(-w if flip else w, region.size.y)), region)


# ---------- personas ----------

func _draw_person() -> void:
	var p: BodyPose = pose
	var cloth: PackedColorArray = Wardrobe.cloth(suit, variant)
	var shield: Foe = actor as Foe if skin == &"escudo" else null
	var shield_behind: bool = shield and sin(shield.look) < -0.45
	if shield_behind:
		_draw_shield(shield)
	Gear.draw_back(self, skin, p, actor, time)
	var b: Vector2 = p.body
	var hip_y: float = -10.0 + maxf(0.0, b.y)
	_leg(Vector2(3.0 + b.x, hip_y), p.far_foot, cloth[0], cloth[1])
	_arm(Vector2(6.0 + b.x, -19.0 + b.y), p.far, p.far_glove, cloth[0], cloth[2])
	_leg(Vector2(-3.0 + b.x, hip_y), p.near_foot, cloth[1], cloth[2])
	_put(&"torso", -6.0 + b.x, -22.0 + b.y)
	var head: StringName = Wardrobe.skin(skin).head
	var at := Vector2(-14.0 + b.x + p.head.x, -21.0 - Atlas.PARTS[head].size.y + b.y + p.head.y)
	_put(head, at.x, at.y)
	if skin == &"prisma":
		_put(&"ribbon", at.x - 2.0, at.y + 5.0)
	if skin == &"rush" and p.blink:
		_put(&"eyelids", 3.0 + b.x + p.head.x, -29.0 + b.y + p.head.y)
	if skin == &"rush" or skin == &"sombra":
		_put(&"scarf_knot", -8.0 + b.x, -25.0 + b.y)
	_arm(Vector2(-5.0 + b.x, -19.0 + b.y), p.near, p.near_glove, cloth[1], cloth[3])
	if shield and not shield_behind:
		_draw_shield(shield)
	Gear.draw_front(self, skin, p, actor, time)


## Codo o rodilla: dobla hacia `bend` (1 adelante, -1 atrás).
func _joint(a: Vector2, b: Vector2, length: float, bend: float) -> Vector2:
	var d: Vector2 = b - a
	var dist: float = maxf(0.01, d.length())
	var h: float = sqrt(maxf(0.0, length * length - dist * dist / 4.0))
	return (a + b) * 0.5 + Vector2(d.y, -d.x) / dist * h * bend


func _limb(a: Vector2, b: Vector2, c: Vector2, w: float, main: Color, light: Color) -> void:
	for pass_index: int in 2:
		var width: float = w + 2.0 if pass_index == 0 else w
		var color: Color = Palette.INK if pass_index == 0 else main
		Pix.line(self, a, b, width, color)
		Pix.line(self, b, c, width, color)
		draw_rect(Rect2(b - Vector2(width, width) * 0.5, Vector2(width, width)), color)
	Pix.line(self, a - Vector2.ONE, b - Vector2.ONE, 1.0, light)


func _leg(hip: Vector2, foot: Vector2, main: Color, light: Color) -> void:
	var ankle: Vector2 = foot + Vector2(0, -4)
	_limb(hip, _joint(hip, ankle, 5.2, -1.0), ankle, 4.0, main, light)
	_put(&"boot_up" if foot.y < -4.0 else &"boot", roundf(foot.x) - 3.0, roundf(foot.y) - 5.0)


func _arm(shoulder: Vector2, hand: Vector2, glove: StringName, main: Color, light: Color) -> void:
	var dist: float = shoulder.distance_to(hand)
	_limb(shoulder, _joint(shoulder, hand, maxf(6.0, dist / 2.0 + 0.4), pose.elbow), hand, 3.0, main, light)
	var size: Vector2 = Atlas.PARTS[glove].size
	_put(glove, hand.x - size.x / 2.0, hand.y - size.y / 2.0)


## Escudo antidisturbios: gira con la mirada y se agrieta al perder guardia.
func _draw_shield(a: Foe) -> void:
	var side := Vector2(cos(a.look) * a.facing, sin(a.look))
	var low: bool = a.open > 0.0
	var w: float = roundf(6.0 + absf(side.y) * 10.0)
	var x: float = roundf(side.x * 13.0 - w / 2.0 + (-4.0 if low else 2.0))
	var y: float = roundf(-31.0 + side.y * 5.0 + (15.0 if low else 0.0))
	var hurt: float = 1.0 - a.guard / GameData.GUARD
	Pix.box(self, Palette.INK, x - 1, y, w + 2, 27)
	Pix.box(self, Palette.INK, x, y - 1, w, 29)
	Pix.box(self, Color("5b2a3a") if low else Color("2b6cb3"), x, y, w, 27)
	Pix.box(self, Color("8a4a5a") if low else Color("64b6f0"), x + 1, y + 1, w - 2, 25)
	Pix.box(self, Color("b06a7a") if low else Color("94d8ff"), x + 1, y + 1, maxf(2.0, roundf(w * 0.35)), 24)
	Pix.box(self, Palette.PAPER, x + 2, y + 3, 1, 8)
	Pix.box(self, Color("d98a2c"), x, y + 16, w, 4)
	Pix.box(self, Palette.INK, x + roundf(w / 2.0) - 1.0, y + 16, 2, 4)
	if hurt > 0.3:
		Pix.line(self, Vector2(x + 2, y + 4), Vector2(x + w - 2, y + 12), 1.0, Palette.INK)
	if hurt > 0.6:
		Pix.line(self, Vector2(x + w - 2, y + 7), Vector2(x + 2, y + 22), 1.0, Palette.INK)


# ---------- robots ----------

func _draw_drone() -> void:
	var y: float = -26.0 + roundf(sin(time * 6.0) * 2.0)
	var wing: float = roundf(cos(time * 9.0)) + (2.0 if walking else 0.0)
	_put(&"drone_flame", -5, y + 15.0 + int(time * 18.0) % 2)
	_put(&"drone_wing", 16, y - 3.0 + wing, true)
	_put(&"drone_body", -10, y)
	_put(&"drone_wing", -15, y - 3.0 + wing)
	if charge > 0.5:
		_put(&"muzzle", 0, y + 2.0)
	elif charge > 0.0:
		_put(&"spark", 0, y + 6.0)


func _draw_gunner() -> void:
	var k: float = roundf(sin(time * 11.0) * 3.0) if walking else 0.0
	var kick: float = roundf(charge * 3.0)
	var y: float = -34.0 + (fmod(absf(k), 2.0) if walking else roundf(sin(time * 3.0) * 0.65))
	_put(&"gunner_leg", 1.0 + k, -11.0 + minf(0.0, k))
	_put(&"gunner_leg", -10.0 - k, -11.0 - maxf(0.0, k))
	_put(&"gunner_body", -7.0 - kick, y + 13.0)
	_put(&"gunner_antenna", -9.0 - kick, y - 4.0)
	_put(&"gunner_head", -8.0 - kick, y)
	_put(&"gunner_pack", -14.0 - kick, y + 16.0)
	_put(&"gunner_gun", -6.0 - kick, y + 13.0)
	_put(&"gunner_arm", -9.0 - kick, y + 12.0)
	if charge > 0.45:
		_put(&"muzzle", 14.0 - kick, y + 14.0)


func _draw_brute() -> void:
	var k: float = roundf(sin(time * 9.0) * 3.0) if walking else 0.0
	var q: float = roundf(charge * 6.0)
	var y: float = -41.0 + (absf(k) - 1.0 if walking else roundf(sin(time * 4.0) * 0.8)) + roundf(q * 0.6)
	_put(&"brute_leg", k, -13.0 + minf(0.0, k))
	_put(&"brute_leg", -13.0 - k, -13.0 - maxf(0.0, k))
	_put(&"brute_shoulder", 18.0 + q, y + 6.0, true)
	_put(&"elbow", 9.0 + q, y + 14.0)
	_put(&"brute_fist", 21.0 + q, y + 17.0 - k - q, true)
	_put(&"brute_body", -11.0 + q, y + 13.0)
	_put(&"brute_head", -7.0 + q, y)
	_put(&"elbow", -16.0 + q, y + 14.0)
	_put(&"brute_shoulder", -18.0 + q, y + 6.0)
	_put(&"brute_fist", -19.0 + k + 2.0 * q, minf(-14.0, y + 17.0 + k + q))


func _draw_boss() -> void:
	var k: float = roundf(sin(time * 9.0) * 4.0) if walking else 0.0
	var q: float = roundf(charge * 5.0)
	var y: float = -62.0 + (absf(k) - 2.0 if walking else roundf(sin(time * 3.0) * 1.3)) + q
	_put(&"boss_leg", 1.0 + k, -18.0 + minf(0.0, k))
	_put(&"boss_leg", -17.0 - k, -18.0 - maxf(0.0, k))
	_put(&"boss_shoulder", 28.0 + q, y + 10.0, true)
	_put(&"elbow", 14.0 + q, y + 29.0)
	_put(&"boss_fist", 30.0 + q, y + 31.0 - k - q, true)
	_put(&"boss_body", -15.0 + q, y + 24.0)
	_put(&"boss_horn", 23.0 + q, y + 1.0, true)
	_put(&"boss_head", -10.0 + q, y + 7.0)
	_put(&"boss_horn", -16.0 + q, y)
	_put(&"elbow", -22.0 + q, y + 28.0)
	_put(&"boss_shoulder", -28.0 + q, y + 9.0)
	_put(&"boss_fist", -30.0 + k + 2.0 * q, minf(-19.0, y + 31.0 + k + q))
	if charge > 0.0:
		_put(&"spark", -7.0 + q, y + 16.0)


func _draw_bomb() -> void:
	var step: float = roundf(sin(time * 22.0) * 2.0) if walking else 0.0
	var y: float = -19.0 + (absf(step) - 1.0 if walking else roundf(sin(time * 5.0) * 0.6)) - (1.0 if charge > 0.0 else 0.0)
	_put(&"bomb_leg", 2, -5.0 + minf(0.0, step))
	_put(&"bomb_leg", -6, -5.0 - maxf(0.0, step))
	_put(&"bomb_body", -7, y)


func _draw_laser() -> void:
	var bob: float = roundf(sin(time * 10.0)) if walking else 0.0
	var kick: float = -3.0 if charge > 0.4 else 0.0
	_put(&"laser_legs", -8, -10)
	_put(&"laser_head", -9.0 + kick, -21.0 + bob)
	if charge > 0.4:
		_put(&"muzzle", 14, -21.0 + bob)
