class_name ChoiceCard
extends Button
## Carta de una oferta: don, módulo, trato o artículo de la tienda.

const BASE: CutBox = preload("res://resources/card_box.tres")
const TOLL := Color("ff8795")

@onready var _key: Label = %Key
@onready var _tag: Label = %Tag
@onready var _icon: TextureRect = %Icon
@onready var _title: Label = %Title
@onready var _text: Label = %Text
@onready var _note: Label = %Note
@onready var _price: Control = %Price
@onready var _cost: Label = %Cost
@onready var _face: Control = %Face


func setup(index: int, tag: String, icon_id: StringName, title: String, description: String, tone: Color, art: Color) -> void:
	_key.text = str(index + 1)
	_tag.text = tag
	_tag.modulate = tone
	_icon.texture = Palette.icon(icon_id)
	_icon.modulate = art
	_title.text = title
	_text.text = _bind(description)
	_note.visible = false
	_price.visible = false
	add_theme_stylebox_override(&"normal", BASE.tinted(tone))
	var hot: CutBox = BASE.tinted(tone)
	hot.border = Color.WHITE
	hot.border_width = 4
	for state: StringName in [&"hover", &"pressed", &"hover_pressed", &"focus"]:
		add_theme_stylebox_override(state, hot)


## Que un «20 %» no se parta entre dos líneas.
static func _bind(text_line: String) -> String:
	return text_line.replace(" %", "\u00a0%")


func set_note(text_line: String) -> void:
	_note.text = _bind(text_line)
	_note.visible = true


## Lo que cuesta un trato, en rojo.
func set_toll(text_line: String) -> void:
	set_note(text_line)
	_note.add_theme_color_override(&"font_color", TOLL)


func set_price(cost: int, affordable: bool, sold: bool) -> void:
	_price.visible = true
	_cost.text = "VENDIDO" if sold else str(cost)
	_face.modulate.a = 1.0 if affordable and not sold else 0.5


## Reparte las cartas en abanico. Usa el desplazamiento visual, así el contenedor no se entera.
func deal(index: int) -> void:
	offset_transform_enabled = true
	offset_transform_position = Vector2(0, 320)
	offset_transform_rotation = (index - 1) * 0.16
	modulate.a = 0.0
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(self, ^"offset_transform_position", Vector2.ZERO, 0.36).set_delay(index * 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, ^"offset_transform_rotation", 0.0, 0.36).set_delay(index * 0.08)
	tween.tween_property(self, ^"modulate:a", 1.0, 0.12).set_delay(index * 0.08)


func refuse() -> void:
	offset_transform_enabled = true
	var tween: Tween = create_tween()
	for x: float in [-6.0, 6.0, -3.0, 0.0]:
		tween.tween_property(self, ^"offset_transform_position:x", x, 0.04)


func _process(_delta: float) -> void:
	var hot: bool = is_hovered() or has_focus()
	_icon.offset_transform_position.y = -absf(sin(Time.get_ticks_msec() * 0.008)) * 5.0 if hot else 0.0
