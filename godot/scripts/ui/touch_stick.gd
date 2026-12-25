class_name TouchStick
extends Control
## Palanca táctil. Nace donde se apoya el pulgar dentro de su zona.

signal moved(direction: Vector2)

const REACH: float = 64.0
const ZONE := Rect2(0.0, 0.25, 0.42, 0.75)   ## Parte de la pantalla que la acepta, márgenes incluidos.

var _finger: int = -1
var _base := Vector2.ZERO
var _knob := Vector2.ZERO


func _ready() -> void:
	resized.connect(reset)
	reset()


func reset() -> void:
	_finger = -1
	_knob = Vector2.ZERO
	_base = size * Vector2(0.42, 0.62)
	moved.emit(Vector2.ZERO)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed and _finger < 0 and ZONE.has_point(touch.position / get_viewport_rect().size):
			_finger = touch.index
			_base = touch.position - global_position
			_move(touch.position)
		elif not touch.pressed and touch.index == _finger:
			reset()
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == _finger:
		_move((event as InputEventScreenDrag).position)


func _move(at: Vector2) -> void:
	_knob = (at - global_position - _base).limit_length(REACH)
	moved.emit(_knob / REACH if _knob.length() > 6.0 else Vector2.ZERO)
	queue_redraw()


func _draw() -> void:
	draw_circle(_base, 88.0, Color("11102766"))
	draw_arc(_base, 88.0, 0.0, TAU, 48, Color("a1f6ea99"), 3.0)
	draw_circle(_base + _knob, 40.0, Color("17ffda") if _finger >= 0 else Color("b5fff6a1"))
