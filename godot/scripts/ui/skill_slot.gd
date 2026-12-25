class_name SkillSlot
extends Control
## Una habilidad en pantalla: icono, recarga y tecla. También sirve de botón táctil.

signal pressed(action: StringName)
signal released(action: StringName)

@export var action: StringName
@export var icon: StringName:
	set(value):
		icon = value
		if is_node_ready():
			_icon.texture = Palette.icon(icon)
@export var tone: Color = Color("17ffda")

## Color del don que la mejora; transparente si no tiene.
var blessing := Color(0, 0, 0, 0)

var _finger: int = -1
var _left: float = 0.0
var _text: String = ""
var _on: bool = false
var _ready_now: bool = false
var _box := CutBox.new()

@onready var _icon: TextureRect = %Icon
@onready var _number: Label = %Number
@onready var _key: Label = %Key


func _ready() -> void:
	_icon.texture = Palette.icon(icon)
	_box.ink_width = 2
	_box.fill_top = Color("110f2d")
	_box.fill_bottom = _box.fill_top


## `left` va de 0 (lista) a 1 (recién usada).
func show_state(left: float, text: String, key: String, on: bool = false) -> void:
	_key.text = key
	if text.is_empty() and not _text.is_empty():
		_hop(-8.0, 1.16)
	_text = text
	_number.text = text
	_on = on
	_ready_now = action == &"ult" and left <= 0.0
	var step: float = ceilf(left * 50.0) / 50.0
	if step != _left:
		_left = step
	queue_redraw()


func _hop(height: float, zoom: float) -> void:
	offset_transform_enabled = true
	offset_transform_position.y = height
	offset_transform_scale = Vector2(zoom, zoom)
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(self, ^"offset_transform_position:y", 0.0, 0.28)
	tween.tween_property(self, ^"offset_transform_scale", Vector2.ONE, 0.28)


func _draw() -> void:
	var color: Color = blessing if blessing.a > 0.0 else tone
	var busy: bool = not _text.is_empty()
	var glow: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)
	if _ready_now or _on:
		color = color.lerp(Color.WHITE, glow * 0.6)
	_box.border = Color("706889") if busy and not _on else color
	_box.lip = Color("f08a16") if _ready_now else color.darkened(0.55)
	_box.fill_top = Color("110f2d").lerp(color, 0.28 if _ready_now or _on else 0.0)
	_box.fill_bottom = _box.fill_top
	_box.draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
	if _left > 0.0:
		var h: float = roundf((size.y - 12.0) * _left)
		draw_rect(Rect2(4, size.y - 8.0 - h, size.x - 8.0, h), Color("07082699"))
	_icon.modulate = Color(color, 0.22 if busy else 1.0)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.device != InputEvent.DEVICE_ID_EMULATION and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if click.pressed:
			pressed.emit(action)
		else:
			released.emit(action)


## Cada dedo va por su cuenta, así se puede mover y atacar a la vez.
func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if not touch or not is_visible_in_tree() or touch.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if touch.pressed and _finger < 0 and get_global_rect().grow(4.0).has_point(touch.position):
		_finger = touch.index
		pressed.emit(action)
	elif not touch.pressed and touch.index == _finger:
		_finger = -1
		released.emit(action)
