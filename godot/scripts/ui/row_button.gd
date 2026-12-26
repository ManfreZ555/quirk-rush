class_name RowButton
extends Button
## Fila con icono, título, explicación y, a la derecha, un precio o un valor.

@onready var _icon: TextureRect = %Icon
@onready var _title: Label = %Title
@onready var _text: Label = %Text
@onready var _pips: HBoxContainer = %Pips
@onready var _coin: TextureRect = %Coin
@onready var _value: Label = %Value


func setup(icon_id: StringName, tone: Color, title: String, description: String = "") -> void:
	_icon.visible = not icon_id.is_empty()
	if _icon.visible:
		_icon.texture = Palette.icon(icon_id)
		_icon.modulate = tone
	_title.text = title
	set_description(description)
	set_value("")


func set_description(description: String) -> void:
	_text.text = description
	_text.visible = not description.is_empty()


func set_value(value: String, with_core: bool = false) -> void:
	_value.text = value
	_coin.visible = with_core


## Rayitas de nivel: `lit` encendidas de `total`.
func set_pips(lit: int, total: int, box := Vector2(12, 7)) -> void:
	for old: Node in _pips.get_children():
		old.queue_free()
	for i: int in total:
		var pip := ColorRect.new()
		pip.custom_minimum_size = box
		pip.color = Palette.MINT if i < lit else Color("3a3868")
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pips.add_child(pip)


func set_locked(locked: bool) -> void:
	modulate.a = 0.6 if locked else 1.0
