class_name Scarf
extends RefCounted
## Bufanda, coleta o capa con física de cuerda.

class Tail:
	var count: int
	var gap: float
	var width: float
	var lag: float
	var now := PackedVector2Array()
	var old := PackedVector2Array()

	func _init(p_count: int, p_gap: float, p_width: float, p_lag: float) -> void:
		count = p_count
		gap = p_gap
		width = p_width
		lag = p_lag

const TICK: float = 1.0 / 120.0

var colors: PackedColorArray   ## Oscuro, medio, claro y brillo.
var _tails: Array[Tail] = []


func _init(length: float, wide: float, p_colors: PackedColorArray) -> void:
	colors = p_colors
	_tails = [Tail.new(10, 3.7 * length, 6.0 * wide, 0.0), Tail.new(8, 3.4 * length, 5.0 * wide, 1.7)]


func update(at: Vector2, facing: int, speed: float, dt: float, time: float) -> void:
	for t: Tail in _tails:
		var anchor := Vector2(at.x - facing * (3.0 + t.lag), at.y + t.lag * 1.2)
		if t.now.is_empty() or t.now[0].distance_to(anchor) > 70.0:
			t.now.clear()
			for i: int in t.count:
				t.now.append(anchor + Vector2(-facing * i * t.gap, i * 0.6))
			t.old = t.now.duplicate()
		var steps: int = maxi(1, roundi(dt / TICK))
		var still: float = maxf(0.0, 1.0 - absf(speed) / 90.0)
		for s: int in steps:
			_swing(t, anchor, facing, still, time, 1.0 / (steps - s))


func _swing(t: Tail, anchor: Vector2, facing: int, still: float, time: float, share: float) -> void:
	var pull: float = TICK * TICK * 4.0
	t.now[0] = t.now[0].lerp(anchor, share)
	t.old[0] = t.now[0]
	for i: int in range(1, t.count):
		var p: Vector2 = t.now[i]
		var next: Vector2 = p + (p - t.old[i]) * 0.95
		t.old[i] = p
		next.x += (-facing * (150.0 * still + 40.0) + sin(time * 3.1 + i * 0.7 + t.lag) * 110.0) * pull
		next.y += (120.0 + t.lag * 60.0 + sin(time * 5.2 - i * 0.85 + t.lag * 2.0) * 470.0 * i / t.count) * pull
		t.now[i] = next
	for pass_index: int in 3:
		for i: int in range(1, t.count):
			var d: Vector2 = t.now[i] - t.now[i - 1]
			var length: float = maxf(0.01, d.length())
			var fix: Vector2 = d * (length - t.gap) / length
			if i == 1:
				t.now[i] -= fix
			else:
				t.now[i - 1] += fix * 0.5
				t.now[i] -= fix * 0.5


func draw(c: CanvasItem, origin: Vector2) -> void:
	for n: int in range(_tails.size() - 1, -1, -1):
		var t: Tail = _tails[n]
		for layer: int in 3:
			for i: int in range(1, t.now.size()):
				var a: Vector2 = t.now[i - 1] - origin
				var b: Vector2 = t.now[i] - origin
				var w: float = maxf(2.0, roundf(t.width * (1.0 - (i - 1.0) / t.count * 0.55)))
				var slope: float = b.y - a.y
				match layer:
					0: Pix.line(c, a, b, w + 2.0, Palette.INK)
					1: Pix.line(c, a, b, w, colors[0] if slope > 0.9 else colors[1])
					2:
						var up := Vector2(0.0, 1.0 - w * 0.5)
						Pix.line(c, a + up, b + up, 2.0 if slope < -0.4 else 1.0, colors[3] if slope < 0.0 else colors[2])
