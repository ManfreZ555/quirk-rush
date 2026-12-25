class_name Captions
extends Node2D
## Cifras de daño, onomatopeyas, bocadillos y barras pequeñas sobre los personajes.

class Note:
	var text: String
	var pos: Vector2
	var vel: Vector2
	var color: Color
	var size: float
	var age: float = 0.0
	var life: float = 0.75
	var shout: bool = false


class Bubble:
	var who: Actor
	var lines: PackedStringArray = []
	var width: float = 0.0
	var age: float = 0.0
	var life: float = 2.2

const BUBBLE_FONT: int = 13

var run: Run = null
var views: Dictionary[Actor, ActorView] = {}
var over_key: String = "E"     ## Tecla o botón que suelta el Límite.
var clock: float = 0.0
var _notes: Array[Note] = []
var _bubbles: Array[Bubble] = []
var _shout_wait: float = 0.0


func clear() -> void:
	_notes.clear()
	_bubbles.clear()


func say(text: String, pos: Vector2, color: Color, size: float = 16.0, vel: Vector2 = Vector2.INF, life: float = 0.75) -> void:
	var n := Note.new()
	n.text = text
	n.pos = pos
	n.color = color
	n.size = size
	n.vel = Vector2(randf_range(-17.0, 17.0), -74.0) if vel == Vector2.INF else vel
	n.life = life
	_notes.append(n)
	if _notes.size() > 60:
		_notes.pop_front()


## Onomatopeya: como mucho una cada tercio de segundo para no tapar la acción.
func shout(text: String, pos: Vector2, color: Color, size: float = 22.0, force: bool = false) -> void:
	if _shout_wait > 0.0 and not force:
		return
	_shout_wait = 0.34
	var n := Note.new()
	n.text = text
	n.pos = Vector2(clampf(pos.x, 50.0, 590.0), maxf(74.0, pos.y))
	n.color = color
	n.size = size
	n.life = 0.62
	n.shout = true
	_notes.append(n)


func bubble(who: Actor, text: String, life: float) -> void:
	_bubbles = _bubbles.filter(func(b: Bubble) -> bool: return b.who != who)
	var b := Bubble.new()
	b.who = who
	b.life = life
	var line: String = ""
	for word: String in text.split(" "):
		var longer: String = word if line.is_empty() else line + " " + word
		if not line.is_empty() and _text_width(longer) > 118.0:
			b.lines.append(line)
			line = word
		else:
			line = longer
	b.lines.append(line)
	for l: String in b.lines:
		b.width = maxf(b.width, _text_width(l) + 14.0)
	_bubbles.append(b)


func _text_width(text: String) -> float:
	return ceilf(Palette.title_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, BUBBLE_FONT).x)


func advance(dt: float, real_dt: float, time: float) -> void:
	clock = time
	_shout_wait -= real_dt
	for n: Note in _notes:
		n.age += dt
		if not n.shout:
			n.pos += n.vel * dt
			n.vel.y *= exp(-dt * 5.0)
	_notes = _notes.filter(func(n: Note) -> bool: return n.age < n.life)
	for b: Bubble in _bubbles:
		b.age += real_dt
	_bubbles = _bubbles.filter(func(b: Bubble) -> bool: return b.age < b.life)
	queue_redraw()


func _draw() -> void:
	if not run:
		return
	for e: Foe in run.enemies:
		if not e.boss and views.has(e):
			_bars(e, views[e])
	if run.hero.over or run.hero.strain > 0.0:
		_gauge(run.hero)
	for n: Note in _notes:
		if n.shout:
			_draw_shout(n)
		else:
			_draw_note(n)
	for b: Bubble in _bubbles:
		_draw_bubble(b)


func _draw_note(n: Note) -> void:
	if n.age / n.life > 0.78 and int(clock * 26.0) % 2:
		return
	var pop: float = 1.55 - n.age * 5.5 if n.age < 0.1 else 1.0
	Pix.label(self, n.text, n.pos, Color.WHITE if n.age < 0.06 else n.color, roundi(n.size * pop))


## Palabra gritada sobre un estallido de picos.
func _draw_shout(n: Note) -> void:
	var k: float = n.age / n.life
	if k > 0.82 and int(clock * 26.0) % 2:
		return
	var zoom: float = 0.4 + Pix.ease_out(k / 0.16) * 0.85 if k < 0.16 else 1.25 - (k - 0.16) * 2.1 if k < 0.28 else 1.0
	var size: int = int(n.size)
	var font: Font = Palette.title_font
	var width: float = font.get_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var half := Vector2(width + size * 1.7, size * 2.0) * 0.5
	var jitter: float = randf_range(-2.0, 2.0) if k < 0.2 else 0.0
	draw_set_transform(Vector2(n.pos.x + jitter, n.pos.y - Pix.ease_out(k) * 12.0).round(), 0.0, Vector2(zoom, zoom))
	for layer: Array in [[1.0, Palette.INK], [0.93, n.color], [0.8, Palette.PAPER]]:
		var grow: float = layer[0]
		var color: Color = layer[1]
		var points := PackedVector2Array([Vector2.ZERO])
		var fan := PackedInt32Array()
		for i: int in 18:
			points.append(Vector2.from_angle(i / 18.0 * TAU + 0.1) * half * grow * (0.66 if i % 2 else 1.0))
			fan.append_array([0, i + 1, (i + 1) % 18 + 1])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), fan, points, PackedColorArray([color]))
	draw_set_transform(Vector2(n.pos.x + jitter, n.pos.y - Pix.ease_out(k) * 12.0).round(), -0.09, Vector2(zoom, zoom))
	var at := Vector2(-width / 2.0, size * 0.3)
	draw_string_outline(font, at, n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Palette.INK)
	draw_string(font, at, n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, n.color.lightened(0.25))
	draw_set_transform(Vector2.ZERO)


## Bocadillo con el texto escribiéndose.
func _draw_bubble(b: Bubble) -> void:
	var color: Color = Palette.MINT
	if GameData.catalog.hero(b.who.id):
		color = GameData.catalog.hero(b.who.id).color
	elif GameData.catalog.ally(b.who.id):
		color = GameData.catalog.ally(b.who.id).color
	var h: float = b.lines.size() * 11.0 + 9.0
	var x: float = roundf(clampf(b.who.pos.x, b.width / 2.0 + 6.0, 634.0 - b.width / 2.0))
	var y: float = roundf(maxf(h + 72.0, b.who.pos.y - (76.0 if b.who.kind == &"ally" else 58.0)))
	var left: float = roundf(x - b.width / 2.0)
	var top: float = y - h - 7.0
	Pix.box(self, Palette.INK, left - 2.0, top, b.width + 4.0, h)
	Pix.box(self, Palette.INK, left, top - 2.0, b.width, h + 4.0)
	Pix.box(self, Palette.PAPER, left, top, b.width, h)
	Pix.box(self, color, left, top + h - 2.0, b.width, 2)
	Pix.poly(self, [Vector2(x - 8, y - 6), Vector2(x + 7, y - 6), Vector2(x, y + 2)], Palette.INK)
	Pix.poly(self, [Vector2(x - 5, y - 7), Vector2(x + 4, y - 7), Vector2(x, y - 2)], Palette.PAPER)
	var budget: int = int(b.age * 46.0)
	for i: int in b.lines.size():
		if budget > 0:
			draw_string(Palette.title_font, Vector2(left + 7.0, top + 12.0 + i * 11.0), b.lines[i].left(budget), HORIZONTAL_ALIGNMENT_LEFT, -1, BUBBLE_FONT, Color("1a1230"))
		budget -= b.lines[i].length()


func _bars(e: Foe, v: ActorView) -> void:
	if v.age < 0.3:
		return
	v.shown_hp = float(e.hp) if v.shown_hp < 0.0 else maxf(e.hp, v.shown_hp - e.max_hp * 0.014)
	var top: float = roundf(e.pos.y - GameData.catalog.foe(e.kind).height - 1.0)
	var left: float = roundf(e.pos.x - 13.0)
	if e.kind == &"escudo" and e.open <= 0.0:
		Pix.box(self, Color("0d0a20"), left - 1, top - 5, 28, 4)
		Pix.box(self, Color("1f4f8f"), left, top - 4, 26, 2)
		Pix.box(self, Color("94d8ff"), left, top - 4, ceilf(26.0 * maxf(0.0, e.guard) / GameData.GUARD), 2)
	if e.hp >= e.max_hp and e.max_armor == 0:
		return
	Pix.box(self, Color("0d0a20"), left - 1, top - 1, 28, 8 if e.max_armor else 5)
	Pix.box(self, Color("4a1636"), left, top, 26, 3)
	Pix.box(self, Color("fff0c8"), left, top, ceilf(26.0 * v.shown_hp / e.max_hp), 3)
	Pix.box(self, Color("e2314f"), left, top, ceilf(26.0 * e.hp / e.max_hp), 3)
	Pix.box(self, Color("ff8a7a"), left, top, ceilf(26.0 * e.hp / e.max_hp), 1)
	if e.max_armor:
		Pix.box(self, Color("5a3a12"), left, top + 4, 26, 2)
		Pix.box(self, Color("ffcf4a"), left, top + 4, ceilf(26.0 * e.armor / e.max_armor), 2)


## Barra del Límite bajo los pies: suéltalo en la zona dorada.
func _gauge(h: Hero) -> void:
	var x: float = roundf(h.pos.x - 17.0)
	var y: float = roundf(h.pos.y + 9.0)
	var hot: bool = h.over and h.limit <= 24.0
	Pix.box(self, Palette.INK, x - 1, y - 1, 36, 5)
	Pix.box(self, Color("1f3f8f"), x, y, 34, 3)
	Pix.box(self, Color("8a5a12"), x, y, 8, 3)
	var fill := Color("7dffe0")
	if h.strain > 0.0:
		fill = Color("576099")
	elif hot:
		fill = Color.WHITE if int(clock * 16.0) % 2 else Color("ffd034")
	Pix.box(self, fill, x, y, roundf(34.0 * h.limit / 100.0), 3)
	if hot:
		Pix.label(self, "¡%s!" % over_key, Vector2(h.pos.x, y + 15.0), Color("ffd034"), 13)
