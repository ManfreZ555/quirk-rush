class_name FocusLines
extends RefCounted
## Cuñas que apuntan al centro, como en una viñeta de impacto.

static var _cache: Dictionary[String, PackedVector2Array] = {}


static func draw(c: CanvasItem, at: Vector2, color: Color, inner: float, seed_value: int) -> void:
	var key: String = "%d/%d" % [int(inner), seed_value]
	if not _cache.has(key):
		_cache[key] = _build(inner, seed_value)
	var points: PackedVector2Array = _cache[key]
	c.draw_set_transform(at.round())
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), PackedInt32Array(range(points.size())), points, PackedColorArray([color]))
	c.draw_set_transform(Vector2.ZERO)


static func _build(inner: float, seed_value: int) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7919 + 11
	var out := PackedVector2Array()
	for i: int in 46:
		var a: float = i / 46.0 * TAU + rng.randf() * 0.09
		var r: float = inner * rng.randf_range(0.8, 1.5)
		var w: float = rng.randf_range(0.012, 0.042)
		out.append(Vector2(cos(a), sin(a) * 0.75) * r)
		out.append(Vector2.from_angle(a - w) * 840.0)
		out.append(Vector2.from_angle(a + w) * 840.0)
	return out
