class_name Geo
extends RefCounted
## Geometría de la arena. El suelo se ve en perspectiva, así que la vertical
## cuenta 1 / FLAT veces más que la horizontal al medir distancias.

const FLAT: float = 0.62
const CENTER := Vector2(320.0, 198.0)


static func dist(a: Vector2, b: Vector2) -> float:
	var dx: float = b.x - a.x
	var dy: float = (b.y - a.y) / FLAT
	return sqrt(dx * dx + dy * dy)


static func angle(from: Vector2, to: Vector2) -> float:
	return atan2((to.y - from.y) / FLAT, to.x - from.x)


## Punto a cierta distancia en una dirección.
static func point(from: Vector2, dir: float, distance: float) -> Vector2:
	return Vector2(from.x + cos(dir) * distance, from.y + sin(dir) * distance * FLAT)


## Diferencia entre dos ángulos, de -PI a PI.
static func turn(from: float, to: float) -> float:
	var d: float = to - from
	return atan2(sin(d), cos(d))


## Mantiene un punto dentro de la arena octogonal.
static func clamp_arena(p: Vector2) -> Vector2:
	var w: float = absf(p.x - CENTER.x)
	var k: float = absf(p.y - CENTER.y) / FLAT
	var z: float = 92.0 * FLAT / 54.0
	var over: float = maxf(0.0, w + z * k - (278.0 + 55.0 * z / FLAT)) / (1.0 + z * z)
	return Vector2(
			CENTER.x + signf(p.x - CENTER.x) * minf(278.0, w - over),
			CENTER.y + signf(p.y - CENTER.y) * minf(109.0, (k - z * over) * FLAT))


## Distancia de un punto al segmento a-b, medida sobre el suelo.
static func segment_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ay: float = a.y / FLAT
	var dx: float = b.x - a.x
	var dy: float = b.y / FLAT - ay
	var px: float = p.x - a.x
	var py: float = p.y / FLAT - ay
	var length: float = dx * dx + dy * dy
	var t: float = clampf((px * dx + py * dy) / (length if length != 0.0 else 1.0), 0.0, 1.0)
	var ex: float = px - t * dx
	var ey: float = py - t * dy
	return sqrt(ex * ex + ey * ey)
