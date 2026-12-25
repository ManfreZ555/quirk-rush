@tool
class_name CutBox
extends StyleBox
## Caja de píxel art con esquinas recortadas. Se edita en el Inspector como cualquier StyleBox.

@export var fill_top := Color("181634ef"):
	set(value):
		fill_top = value
		emit_changed()
@export var fill_bottom := Color("181634ef"):
	set(value):
		fill_bottom = value
		emit_changed()
@export var border := Color("9997bc"):
	set(value):
		border = value
		emit_changed()
@export_range(0, 8) var border_width: int = 2:
	set(value):
		border_width = value
		emit_changed()
@export var ink := Color("08071e"):
	set(value):
		ink = value
		emit_changed()
@export_range(0, 8) var ink_width: int = 3:
	set(value):
		ink_width = value
		emit_changed()
## Franja oscura de abajo, que da grosor a los botones.
@export var lip := Color("0b0924"):
	set(value):
		lip = value
		emit_changed()
@export_range(0, 12) var lip_height: int = 5:
	set(value):
		lip_height = value
		emit_changed()
@export var shine := Color(1, 1, 1, 0):
	set(value):
		shine = value
		emit_changed()
@export_range(0, 12) var shine_height: int = 4:
	set(value):
		shine_height = value
		emit_changed()
@export_range(0, 12) var cut: int = 8:
	set(value):
		cut = value
		emit_changed()


## Copia de esta caja con otro color de acento.
func tinted(tone: Color, base := Color("191737")) -> CutBox:
	var box: CutBox = duplicate()
	box.border = tone
	box.fill_top = Color("26244d").lerp(tone, 0.24)
	box.fill_bottom = base
	return box


func _draw(canvas: RID, rect: Rect2) -> void:
	var area := Rect2(rect.position.round(), rect.size.round())
	if ink_width > 0:
		_slab(canvas, area, cut, ink, ink)
	area = area.grow(-ink_width)
	if border_width > 0:
		_slab(canvas, area, cut, border, border)
	area = area.grow(-border_width)
	_slab(canvas, area, cut, fill_top, fill_bottom)
	var side: int = 0 if cut == 0 else cut / 2
	if lip_height > 0 and lip.a > 0.0:
		RenderingServer.canvas_item_add_rect(canvas, Rect2(area.position.x + side, area.end.y - lip_height, area.size.x - side * 2, lip_height), lip)
	if shine.a > 0.0:
		RenderingServer.canvas_item_add_rect(canvas, Rect2(area.position.x + side, area.position.y, area.size.x - side * 2, shine_height), shine)


## Rectángulo con las esquinas en escalera y degradado vertical.
func _slab(canvas: RID, area: Rect2, notch: int, top: Color, bottom: Color) -> void:
	if notch == 0:
		_band(canvas, area, area, top, bottom)
		return
	var half: int = notch / 2
	_band(canvas, Rect2(area.position.x + notch, area.position.y, area.size.x - notch * 2, half), area, top, bottom)
	_band(canvas, Rect2(area.position.x + half, area.position.y + half, area.size.x - half * 2, half), area, top, bottom)
	_band(canvas, Rect2(area.position.x, area.position.y + notch, area.size.x, area.size.y - notch * 2), area, top, bottom)
	_band(canvas, Rect2(area.position.x + half, area.end.y - notch, area.size.x - half * 2, half), area, top, bottom)
	_band(canvas, Rect2(area.position.x + notch, area.end.y - half, area.size.x - notch * 2, half), area, top, bottom)


func _band(canvas: RID, r: Rect2, area: Rect2, top: Color, bottom: Color) -> void:
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	if top == bottom:
		RenderingServer.canvas_item_add_rect(canvas, r, top)
		return
	var a: Color = top.lerp(bottom, (r.position.y - area.position.y) / area.size.y)
	var b: Color = top.lerp(bottom, (r.end.y - area.position.y) / area.size.y)
	RenderingServer.canvas_item_add_polygon(canvas, [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], [a, a, b, b])
