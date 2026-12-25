class_name SetPiece
extends Node2D
## Objetos de la sala que se ordenan en profundidad con los personajes:
## columnas, barriles, civiles y la recompensa.

var prop: Sim.Prop = null
var civil: Sim.Civil = null
var pickup: Sim.Pickup = null
var clock: float = 0.0
var age: float = 0.0

static var _looks: Array[PackedColorArray] = [Palette.hexes("c98a5a 5a3228 ffd34c 33405a"), Palette.hexes("f7d3bd e8ecff 7dffb0 4d2230"), Palette.hexes("8f5638 1a1230 ff8be0 222544"), Palette.hexes("e0a08e c9602a 6fe3ff 3b1f66")]


func sync(time: float, dt: float) -> void:
	clock = time
	age += dt
	position = (prop.pos if prop else civil.pos if civil else pickup.pos).round()
	queue_redraw()


func _draw() -> void:
	if prop:
		if prop.kind == &"pillar":
			_pillar()
		else:
			_barrel()
	elif civil:
		if civil.state != &"gone":
			_civil()
	elif pickup:
		if pickup.kiosk:
			_kiosk()
		else:
			_reward()


func _box(color: String, x: float, y: float, w: float, h: float) -> void:
	draw_rect(Rect2(roundf(x), roundf(y), w, h), Color(color))


func _pillar() -> void:
	Pix.oval(self, Vector2(2, 3), 21, Color("0a062688"))
	_box("0d0c22", -16, -41, 32, 48)
	_box("0d0c22", -18, -2, 36, 10)
	_box("222544", -15, -34, 30, 34)
	_box("333965", -15, -34, 9, 34)
	_box("576099", -13, -34, 3, 34)
	_box("191934", 9, -34, 6, 34)
	_box("576099", -15, -40, 30, 8)
	_box("929ad1", -15, -40, 30, 2)
	_box("191934", -9, -38, 18, 4)
	var f: int = int(clock * 14.0) % 4
	for i: int in 4:
		_box("333965" if (i + f) % 4 else "747ca3", -8 + i * 4, -37, 3, 2)
		_box("0d0c22", -5, -25 + i * 4, 12, 2)
	_box("333965", -17, -1, 34, 6)
	_box("576099", -17, -1, 34, 1)
	for i: int in 4:
		_box("e8a22a", -15 + i * 9, 1, 5, 3)
	_box("0c4761", -3, -30, 8, 2)
	_box("19ffdc", -3, -30, 2.0 + floorf((sin(clock * 3.0 + position.x) + 1.0) * 3.0), 2)


func _barrel() -> void:
	var lit: bool = prop.fuse > 0.0
	var hot: bool = lit and int(prop.fuse * 24.0) % 2 == 1
	var puff: float = 1.0 if lit else 0.0
	var x: float = roundf(sin(clock * 90.0) * 1.5) if lit else 0.0
	Pix.oval(self, Vector2(1, 2), 13, Color("0a062688"))
	if lit:
		Pix.oval(self, Vector2.ZERO, 58, Color("ff9b2e30"))
		Pix.dashes(self, Vector2.ZERO, 58, Color("ffd034"), 12, clock * 2.0)
	_box("0d0c22", x - 9 - puff, -23, 18 + puff * 2, 26)
	_box("0d0c22", x - 7, -25, 14, 29)
	_box("fffdf1" if hot else "c22f4a", x - 8 - puff, -22, 16 + puff * 2, 23)
	_box("fff0a3" if hot else "ff5b50", x - 6, -22, 4, 23)
	_box("ffb3a0", x - 5, -21, 1, 20)
	_box("ffdd59" if hot else "7d1c3c", x + 4, -22, 4 + puff, 23)
	_box("929ad1", x - 7, -24, 14, 3)
	_box("576099", x - 4, -23, 8, 1)
	_box("ffd34c", x - 8, -14, 16, 8)
	for i: int in 3:
		_box("0d0c22", x - 6 + i * 5, -14, 2, 8)
	_box("ffdd59" if hot else "7d1c3c", x - 8, -4, 16, 1)


func _civil() -> void:
	var look: PackedColorArray = _looks[civil.look]
	var skin: Color = look[0]
	var hair: Color = look[1]
	var shirt: Color = look[2]
	var legs: Color = look[3]
	var t: float = clock + civil.pos.x
	var trapped: bool = civil.state == &"trapped"
	var joy: bool = civil.state == &"free" and not civil.running
	var k: float = sin(t * 18.0) * 3.0 if civil.running else 0.0
	var y: float = roundf(-2.0 * absf(sin(t * 18.0)) if civil.running else -5.0 * absf(sin(t * 10.0)) if joy else sin(t * 22.0) * 0.6)
	var ink: Color = Palette.INK
	Pix.oval(self, Vector2.ZERO, 9, Palette.SHADE, 0.38)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(civil.facing, 1))
	Pix.box(self, ink, -5.0 - minf(0.0, k), -7, 5, 8)
	Pix.box(self, ink, minf(0.0, k), -7, 5, 8)
	Pix.box(self, legs, -4.0 - minf(0.0, k), -7, 3, 6)
	Pix.box(self, legs, 1.0 + minf(0.0, k), -7, 3, 6)
	Pix.box(self, ink, -6, -16 + y, 12, 11)
	Pix.box(self, shirt, -5, -15 + y, 10, 9)
	Pix.box(self, Color("ffffff40"), -5, -15 + y, 3, 9)
	Pix.box(self, ink, -6, -26 + y, 13, 11)
	Pix.box(self, skin, -4, -24 + y, 10, 8)
	Pix.box(self, hair, -5, -25 + y, 11, 4)
	Pix.box(self, hair, -5, -24 + y, 3, 7)
	if civil.look == 1:
		Pix.box(self, hair, -8, -25 + y, 3, 9)
	Pix.box(self, ink, 1, -20 + y, 1, 2)
	Pix.box(self, ink, 4, -20 + y, 1, 2)
	Pix.box(self, Color("7d1c3c") if trapped else Color("8a3a3a"), 2, -17 + y, 3, 2 if trapped else 1)
	if trapped or joy:
		var w: float = roundf(sin(t * 9.0) * 1.4)
		for side: int in 2:
			var x: float = 7.0 if side else -10.0
			var dy: float = y + (w if side else -w)
			Pix.box(self, ink, x, -22 + dy, 4, 8)
			Pix.box(self, shirt, x + 1, -17 + dy, 2, 3)
			Pix.box(self, skin, x + 1, -21 + dy, 2, 4)
	else:
		Pix.box(self, ink, -8, -15 + y, 4, 8)
		Pix.box(self, skin, -7, -14 + y, 2, 6)
	draw_set_transform(Vector2.ZERO)
	if trapped:
		_rubble(civil.progress)


func _rubble(p: float) -> void:
	var fall: float = roundf(p * 5.0)
	for r: Rect2 in [Rect2(-13, -5, 9, 8), Rect2(4, -4, 10, 7), Rect2(-6, 0, 12, 6)]:
		var x: float = r.position.x * (1.0 + p * 0.5)
		var y: float = r.position.y + fall
		_box("0d0c22", x - 1, y - 1, r.size.x + 2, r.size.y + 2)
		_box("333965", x, y, r.size.x, r.size.y)
		_box("576099", x, y, r.size.x, 2)
		_box("e8a22a", x + 2, y + 3, 3, 1)


func _kiosk() -> void:
	var bob: float = roundf(sin(clock * 3.0))
	Pix.oval(self, Vector2(0, 4), 34, Color("0a062688"))
	_box("0d0c22", -31, -52, 62, 58)
	_box("222544", -29, -34, 58, 38)
	_box("0c4761", -24, -34, 48, 19)
	var goods: PackedStringArray = ["ff5f80", "7dffb0", "ffd34c", "c58bff", "6fe3ff"]
	for i: int in 5:
		_box(goods[i], -21 + i * 9 + (3 if i > 1 else 0), -20, 4, 4)
	_box("333965", -10, -34 + bob, 20, 16)
	_box("929ad1", -10, -34 + bob, 20, 1)
	_box("0a0823", -8, -32 + bob, 16, 9)
	var blink: float = 1.0 if fmod(clock, 3.0) < 0.12 else 3.0
	_box("6fe3ff", -5, -30 + bob, 2, blink)
	_box("6fe3ff", 3, -30 + bob, 2, blink)
	_box("6fe3ff", -2, -26 + bob, 4, 1)
	var wave: float = roundf(sin(clock * 9.0) * 2.0)
	_box("576099", 13, -26 + wave, 4, 9)
	_box("929ad1", 12, -29 + wave, 6, 4)
	_box("576099", -29, -15, 58, 4)
	_box("929ad1", -29, -15, 58, 1)
	_box("333965", -26, -8, 52, 10)
	Pix.icon(self, &"coin", Vector2(0, -3), 10, Color("ffd34c"))
	for i: int in 8:
		var w: float = roundf(sin(clock * 2.4 + i * 0.7))
		_box("fff3d6" if i % 2 else "ff5f80", -32 + i * 8, -52, 8, 14 + w)
		_box("d6c3a4" if i % 2 else "c22f4a", -32 + i * 8, -40 + w, 8, 3)
	for i: int in 9:
		_box("7a4a12" if (i + int(clock * 4.0)) % 3 else "fff0a3", -32 + i * 8, -54, 2, 2)
	Pix.label(self, "TIENDA", Vector2(0, -59), Color("6fe3ff"), 14)


func _reward() -> void:
	var color: Color = GameData.reward_color(pickup.reward)
	var drop: float = Pix.unit(age / 0.4)
	var y: float = -18.0 + sin(clock * 3.4) * 3.0 - (1.0 - Pix.ease_out(drop)) * 90.0
	for i: int in 3:
		Pix.box(self, Color(color, 0.1), -13 + i * 4, -110, 26 - i * 8, 110)
	Pix.oval(self, Vector2.ZERO, 15, Color("0a062670"))
	Pix.dashes(self, Vector2.ZERO, 20.0 + sin(clock * 5.0) * 2.0, color, 6, clock * 0.7)
	for i: int in 4:
		var a: float = clock * 2.6 + i * PI / 2.0
		Pix.box(self, Color.WHITE if i % 2 else color, cos(a) * 19.0, y + sin(a) * 7.0, 2, 2)
	Pix.oval(self, Vector2(0, y), 15, Palette.INK, 1.0)
	Pix.ring(self, Vector2(0, y), 14, color, 2.0, 1.0)
	Pix.icon(self, GameData.reward_icon(pickup.reward), Vector2(0, y), 16, Color.WHITE if fmod(clock * 1.1, 1.6) < 0.12 else color)
	if drop >= 1.0:
		Pix.label(self, GameData.reward_name(pickup.reward).to_upper(), Vector2(0, y - 22.0), Color.WHITE, 14)
