class_name Cutin
extends Control
## Planos de cine: la definitiva y el cara a cara del Festival. El mundo espera mientras duran.

signal finished

const ULT_TIME: float = 0.56
const DUEL_TIME: float = 1.5
const RUSH_ART := Rect2(820, 60, 830, 300)   ## Recorte de la portada con la cara de Rush.

@export var cover: Texture2D

var _heroes: Array[HeroData] = []
var _age: float = 0.0
var _life: float = 0.0


func is_playing() -> bool:
	return visible


func play_ultimate(id: StringName) -> void:
	_start([GameData.catalog.hero(id)], ULT_TIME)


func play_duel(hero: StringName, rival: StringName) -> void:
	_start([GameData.catalog.hero(hero), GameData.catalog.hero(rival)], DUEL_TIME)


func stop() -> void:
	visible = false


func _start(heroes: Array[HeroData], seconds: float) -> void:
	_heroes = heroes
	_age = 0.0
	_life = seconds
	visible = true


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	queue_redraw()
	if _age >= _life:
		visible = false
		finished.emit()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("05031ab0"))
	if _heroes.size() == 1:
		var k: float = _age / _life
		var from: float = Pix.ease_in(Pix.unit((k - 0.86) / 0.14)) * size.x
		var open: float = Pix.ease_out(Pix.unit(k / 0.22))
		_lane(_heroes[0], size.y * 0.3, size.y * 0.36, open, from, false, (1.0 - Pix.ease_out(Pix.unit(k * 1.6))) * 200.0)
		_word(_heroes[0].ultimate_name, Vector2(size.x * 0.05, size.y * 0.535), 94, _heroes[0].color, _age - 0.08)
		return
	var slide: float = 1.0 - Pix.ease_out(Pix.unit(_age / 0.34))
	_lane(_heroes[0], size.y * 0.04, size.y * 0.44, 1.0, 0.0, false, 0.0, -slide * size.x)
	_lane(_heroes[1], size.y * 0.5, size.y * 0.44, 1.0, 0.0, true, 0.0, slide * size.x)
	_word(_heroes[0].title.to_upper(), Vector2(size.x * 0.04, size.y * 0.33), 88, _heroes[0].color, _age - 0.15)
	_word(_heroes[1].title.to_upper(), Vector2(size.x * 0.7, size.y * 0.8), 88, _heroes[1].color, _age - 0.15)
	_word("VS", size * Vector2(0.44, 0.545), 170, Palette.GOLD, _age - 0.32)


## Franja inclinada: borde, trama de tebeo y retrato.
func _lane(hero: HeroData, top: float, h: float, open: float, from: float, mirrored: bool, push: float, shift: float = 0.0) -> void:
	var w: float = size.x
	var mid: float = top + h * 0.5
	var at := func(u: float, v: float) -> Vector2:
		return Vector2(from + (w - from) * u + shift, lerpf(mid, top + h * (0.26 * (1.0 - u) + 0.74 * v), open))
	var shape := func(a: float, b: float) -> PackedVector2Array:
		return [at.call(0.0, a), at.call(1.0, a), at.call(1.0, b), at.call(0.0, b)]
	draw_colored_polygon(shape.call(0.0, 1.0), hero.color)
	if open < 0.1:
		return
	var inner: PackedVector2Array = shape.call(0.04, 0.96)
	draw_colored_polygon(inner, Color("0d0c22"))
	var dots := PackedVector2Array()
	for row: int in 22:
		for col: int in 90:
			var u: float = (col + (0.5 if row % 2 else 0.0)) / 90.0
			dots.append(at.call(u, 0.06 + row * 0.0415))
	for i: int in dots.size():
		draw_rect(Rect2(dots[i], Vector2(4, 4)), Color(hero.color, 0.42 * (1.0 - float(i % 90) / 90.0 if not mirrored else float(i % 90) / 90.0)))
	for i: int in 5:
		var v: float = 0.12 + i * 0.19 + fmod(_age * 0.5, 0.02)
		draw_line(at.call(0.0, v), at.call(1.0, v), Color(1, 1, 1, 0.3), 2.0)
	_portrait(hero, inner, top, h, mirrored, push + shift)


func _portrait(hero: HeroData, inner: PackedVector2Array, top: float, h: float, mirrored: bool, push: float) -> void:
	var is_rush: bool = hero.id == &"rush"
	var texture: Texture2D = cover if is_rush else Palette.portraits
	var region: Rect2 = RUSH_ART if is_rush else Rect2(0, maxi(0, Atlas.FACES.find(hero.id)) * 40, 40, 40)
	var height: float = h * (0.98 if is_rush else 1.04)
	var area := Rect2(0, top + h * 0.02, height * region.size.x / region.size.y, height)
	area.position.x = (0.0 if is_rush else size.x * 0.1) if mirrored else size.x - area.size.x - (0.0 if is_rush else size.x * 0.12)
	area.position.x += push
	var frame: PackedVector2Array = [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]
	for part: PackedVector2Array in Geometry2D.intersect_polygons(frame, inner):
		var uvs := PackedVector2Array()
		var colors := PackedColorArray()
		for p: Vector2 in part:
			var u: Vector2 = (p - area.position) / area.size
			if mirrored:
				u.x = 1.0 - u.x
			uvs.append((region.position + u * region.size) / texture.get_size())
			colors.append(Color(1, 1, 1, Pix.unit(u.x * 40.0) if is_rush else 1.0))
		draw_polygon(part, colors, uvs, texture)


## Rótulo que entra de golpe.
func _word(text: String, at: Vector2, font_size: int, tone: Color, age: float) -> void:
	if age <= 0.0:
		return
	var k: float = Pix.ease_out(Pix.unit(age / 0.2))
	var zoom: float = lerpf(1.6, 1.0, k)
	var font: Font = Palette.title_font
	draw_set_transform(at + Vector2((k - 1.0) * 220.0, 0.0), -0.06, Vector2(zoom, zoom))
	draw_string_outline(font, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 14, Color(tone, 0.35 * k))
	draw_string(font, Vector2(6, 7), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("0a0823", k))
	draw_string(font, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(tone if text == "VS" else Color.WHITE, k))
	draw_set_transform(Vector2.ZERO)
