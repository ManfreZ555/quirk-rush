class_name Pix
extends RefCounted
## Formas de píxel art para dibujar dentro de `_draw`. La arena se pinta a
## 640 × 360, así que todo lo que pasa por aquí sale ya pixelado.

const FLAT: float = Geo.FLAT


static func ease_out(t: float) -> float:
	return 1.0 - pow(1.0 - t, 3.0)


static func ease_in(t: float) -> float:
	return t * t * t


static func unit(t: float) -> float:
	return clampf(t, 0.0, 1.0)


static func faded(color: Color, alpha: float) -> Color:
	return Color(color, color.a * alpha)


static func box(c: CanvasItem, color: Color, x: float, y: float, w: float, h: float) -> void:
	c.draw_rect(Rect2(roundf(x), roundf(y), w, h), color)


## Trazo con los extremos cuadrados.
static func line(c: CanvasItem, a: Vector2, b: Vector2, w: float, color: Color) -> void:
	if w <= 1.0:
		c.draw_line(a, b, color, -1.0)
		return
	var along: Vector2 = (b - a).normalized() * w * 0.4
	if a.distance_squared_to(b) < 1.0:
		c.draw_rect(Rect2((a - Vector2(w, w) * 0.5).round(), Vector2(w, w)), color)
		return
	c.draw_line(a - along, b + along, color, w)


## Óvalo tumbado sobre el suelo.
static func oval(c: CanvasItem, at: Vector2, r: float, color: Color, flat: float = FLAT) -> void:
	if r < 0.5:
		return
	c.draw_set_transform(at.round(), 0.0, Vector2(1.0, flat))
	c.draw_circle(Vector2.ZERO, r, color)
	c.draw_set_transform(Vector2.ZERO)


static func ring(c: CanvasItem, at: Vector2, r: float, color: Color, width: float, flat: float = FLAT) -> void:
	if r < 1.0:
		return
	c.draw_set_transform(at.round(), 0.0, Vector2(1.0, flat))
	c.draw_arc(Vector2.ZERO, maxf(0.5, r - width * 0.5), 0.0, TAU, clampi(int(r * 0.6), 12, 72), color, maxf(1.0, width))
	c.draw_set_transform(Vector2.ZERO)


## Anillo discontinuo que gira.
static func dashes(c: CanvasItem, at: Vector2, r: float, color: Color, count: int, spin: float, size: float = 2.0, fill: float = 0.55) -> void:
	var points := PackedVector2Array()
	var step: float = TAU / count
	for i: int in count:
		var a: float = (i - spin) * step
		var pieces: int = maxi(2, int(r * step * fill / 4.0))
		for k: int in pieces:
			var p: float = a + step * fill * k / pieces
			var q: float = a + step * fill * (k + 1) / pieces
			points.append(at + Vector2(cos(p) * r, sin(p) * r * FLAT))
			points.append(at + Vector2(cos(q) * r, sin(q) * r * FLAT))
	c.draw_multiline(points, color, -1.0 if size <= 1.0 else size)


static func poly(c: CanvasItem, points: PackedVector2Array, color: Color) -> void:
	if points.size() == 3 or points.size() == 4:
		c.draw_primitive(points, PackedColorArray([color]), PackedVector2Array())
		return
	var fan := PackedInt32Array()
	for i: int in range(1, points.size() - 1):
		fan.append_array([0, i, i + 1])
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), fan, points, PackedColorArray([color]))


static func icon(c: CanvasItem, id: StringName, at: Vector2, size: float, color: Color) -> void:
	c.draw_texture_rect_region(Palette.icons, Rect2((at - Vector2(size, size) * 0.5).round(), Vector2(size, size)), Palette.icon_region(id), color)


## Texto centrado con contorno.
static func label(c: CanvasItem, text: String, at: Vector2, color: Color, size: int = 16, outline := Color("11102a")) -> void:
	var font: Font = Palette.title_font
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := Vector2(roundf(at.x - w * 0.5), roundf(at.y))
	c.draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, outline)
	c.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## Rayo quebrado con ramas. Cambia en cada fotograma.
static func lightning(c: CanvasItem, a: Vector2, b: Vector2, ramp: PackedColorArray, width: float = 2.0, wild: float = 8.0, fork: float = 0.25) -> void:
	var n: int = maxi(2, roundi(a.distance_to(b) / 13.0))
	var points := PackedVector2Array([a])
	for i: int in range(1, n):
		points.append(a.lerp(b, float(i) / n) + Vector2(randf_range(-wild, wild), randf_range(-wild, wild) * 0.75))
	points.append(b)
	c.draw_polyline(points, ramp[3], width + 3.0)
	c.draw_polyline(points, ramp[2], width + 1.0)
	c.draw_polyline(points, ramp[0], maxf(1.0, width - 1.0))
	for p: Vector2 in points:
		if randf() < fork:
			var dir: float = (b - a).angle() + randf_range(-1.2, 1.2)
			c.draw_line(p, p + Vector2.from_angle(dir) * randf_range(7.0, 20.0), ramp[1], -1.0)


## Media luna de un tajo: `k` va de 0 a 1.
static func slash(c: CanvasItem, at: Vector2, dir: float, reach: float, half: float, side: int, k: float, ramp: PackedColorArray, heavy: bool) -> void:
	var head: float = ease_out(unit(k / 0.42))
	var tail: float = pow(unit((k - 0.24) / 0.76), 1.6)
	if head - tail < 0.02:
		return
	var deep: float = reach * (0.52 if heavy else 0.36) * (1.0 - k * 0.45)
	var steps: int = 18
	for layer: int in 4:
		var outer: float = [0.86, 0.66, 0.36, 0.16][layer]
		var color: Color = ramp[3 - layer]
		if layer == 0:
			color.a = 0.75
		var points := PackedVector2Array()
		var fan := PackedInt32Array()
		for i: int in steps + 1:
			var u: float = float(i) / steps
			var a: float = dir + ((tail + (head - tail) * u) * 2.0 * half - half) * side
			var thick: float = deep * pow(u, 0.75) * minf(1.0, (1.0 - u) * 9.0 + 0.25) * outer
			var ray := Vector2(cos(a), sin(a) * FLAT)
			points.append(at + ray * reach)
			points.append(at + ray * maxf(reach * 0.3, reach - thick))
			if i < steps:
				var q: int = i * 2
				fan.append_array([q, q + 1, q + 2, q + 1, q + 3, q + 2])
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), fan, points, PackedColorArray([color]))


## Aguja de cristal: contorno y tres caras.
static func crystal(c: CanvasItem, at: Vector2, w: float, h: float, tilt: float, ramp: PackedColorArray) -> void:
	var tip: Vector2 = at + Vector2(tilt, -h)
	poly(c, [at + Vector2(-w - 1.0, 1.0), at + Vector2(w + 1.0, 1.0), tip + Vector2(1.5, -2.0), tip + Vector2(-1.5, -2.0)], Palette.INK)
	poly(c, [at + Vector2(-w, 0.0), at + Vector2(w, 0.0), tip], ramp[3])
	poly(c, [at + Vector2(-w, 0.0), at + Vector2(w * 0.25, 0.0), tip], ramp[2])
	poly(c, [at + Vector2(-w * 0.7, 0.0), at + Vector2(-w * 0.15, 0.0), tip], ramp[1])
