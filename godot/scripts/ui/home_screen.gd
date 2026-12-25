class_name HomeScreen
extends Screen
## Portada y menú principal.

@onready var _continue: Button = %Continue
@onready var _play: Button = %Play
@onready var _menu: Control = %Menu
@onready var _cover: Control = %Cover
@onready var _logo: Control = %Logo
@onready var _version: Label = %Version
@onready var _hints: Control = %Hints
@onready var _buttons: Control = %Buttons


func _ready() -> void:
	for pair: Array in [[_continue, &"continue"], [_play, &"play"], [%Base, &"base"], [%Help, &"help"], [%Options, &"options"], [%Quit, &"exit"]]:
		link(pair[0], pair[1])
	_version.text = "v" + str(ProjectSettings.get_setting("application/config/version"))
	(%Quit as Control).visible = not OS.has_feature("web") and not OS.has_feature("mobile")


## Con una partida a medias, «Seguir» pasa a ser la opción principal.
func refresh(has_run: bool, touch: bool) -> void:
	_continue.visible = has_run
	_play.text = "NUEVA" if has_run else "JUGAR"
	_play.theme_type_variation = &"" if has_run else &"PrimaryButton"
	first = _continue if has_run else _play
	_hints.visible = not touch


## Al fondo, detrás de otra pantalla, solo queda la ilustración.
func show_menu(on: bool) -> void:
	_menu.visible = on
	_hints.visible = on and _hints.visible
	if on:
		_animate()


func _animate() -> void:
	_logo.pivot_offset = _logo.size / 2.0
	_logo.scale = Vector2(0.7, 0.7)
	_logo.modulate.a = 0.0
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(_logo, ^"scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_logo, ^"modulate:a", 1.0, 0.25)
	_buttons.modulate.a = 0.0
	tween.tween_property(_buttons, ^"modulate:a", 1.0, 0.3).set_delay(0.25)


func _process(_delta: float) -> void:
	if not visible:
		return
	var t: float = Time.get_ticks_msec() / 1000.0
	_logo.rotation = sin(t * 1.25) * 0.008
	var mouse: Vector2 = get_local_mouse_position() / size - Vector2(0.5, 0.5)
	_cover.position = _cover.position.lerp(-size * 0.015 - mouse.limit_length(0.7) * size * 0.014, 0.06)
	_cover.size = size * 1.03
