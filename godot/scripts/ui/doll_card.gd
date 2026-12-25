class_name DollCard
extends Button
## Ficha con un muñeco animado: trajes y compañeros de clase.

@onready var doll: Doll = %Doll
@onready var _title: Label = %Title
@onready var _tag: Label = %Tag
@onready var _text: Label = %Text


func setup(title: String, tag: String, description: String, tone: Color, chosen: bool, locked: bool) -> void:
	_title.text = title
	_tag.text = tag
	_text.text = description
	_text.visible = not description.is_empty()
	button_pressed = chosen
	modulate.a = 0.55 if locked else 1.0
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		var box: CutBox = get_theme_stylebox(state).duplicate()
		box.fill_top = Color("1d1b40").lerp(tone, 0.32)
		box.fill_bottom = Color("141232")
		add_theme_stylebox_override(state, box)
	if not description.is_empty():
		_tag.add_theme_color_override(&"font_color", Color("9a98c4") if locked else tone)
