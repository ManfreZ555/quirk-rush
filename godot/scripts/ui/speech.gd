class_name Speech
extends HBoxContainer
## Un personaje que habla: la frase se escribe sola y el retrato mueve la boca y parpadea.

const LETTERS_PER_SECOND: float = 46.0

@export var frame: PanelContainer

var _face: StringName
var _shown: float = 0.0
var _blink: float = 2.0
var _blip: float = 0.0
var _said: String = ""

@onready var _portrait: TextureRect = %Portrait
@onready var _name: Label = %Name
@onready var _tag: Label = %Tag
@onready var _line: Label = %Line


func say(face: StringName, title: String, tag: String, tone: Color, line: String) -> void:
	_face = face
	_name.text = title
	_name.add_theme_color_override(&"font_color", tone)
	_tag.text = tag.to_upper()
	_line.text = line
	var box: CutBox = frame.get_theme_stylebox(&"panel").duplicate()
	box.ink = tone
	box.fill_top = Color("141233").lerp(tone, 0.26)
	box.fill_bottom = box.fill_top
	frame.add_theme_stylebox_override(&"panel", box)
	var key: String = face + line
	_shown = float(line.length()) if key == _said else 0.0
	_said = key


func is_talking() -> bool:
	return _shown < _line.text.length()


func skip() -> void:
	_shown = _line.text.length()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or _face.is_empty():
		return
	var talking: bool = is_talking()
	_shown += delta * LETTERS_PER_SECOND
	_line.visible_characters = int(_shown)
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(1.8, 4.0)
	_blip -= delta
	if talking and _blip <= 0.0:
		_blip = 0.09
		Sound.play(&"blip")
	var mouth: int = 1 if talking and int(_shown / 4.0) % 2 == 0 else 0
	_portrait.texture = Palette.portrait(_face, 2 if _blink < 0.0 else mouth)
