class_name PlayerInput
extends Node
## Junta teclado, ratón, mando y pantalla táctil en lo que entiende la partida.

signal device_changed(device: Device)

enum Device { KEYBOARD, PAD, TOUCH }

const HELD: Array[StringName] = [&"fire", &"special", &"dash", &"shock", &"ult"]
const TAPPED: Array[StringName] = [&"over", &"ally"]
## Tecla y botón de mando que se enseñan en pantalla.
const KEYS: Dictionary[StringName, Array] = {
	&"fire": ["Clic izq.", "X", "Ataque"], &"special": ["Clic der.", "Y", "Especial"], &"dash": ["Espacio", "A", "Esquivar"], &"shock": ["Q", "B", "Pulso"],
	&"over": ["E", "LB", "Límite"], &"ally": ["F", "RB", "Aliado"], &"ult": ["R", "RT", "Definitiva"],
}

var device: Device = Device.KEYBOARD
var enabled: bool = false:
	set(value):
		enabled = value
		clear()

var _held: Dictionary[StringName, bool] = {}
var _taps: Dictionary[StringName, bool] = {}
var _touched: Dictionary[StringName, bool] = {}
var _stick := Vector2.ZERO
var _mouse := Vector2.ZERO
var _aims_with_mouse: bool = false


func _ready() -> void:
	if DisplayServer.is_touchscreen_available():
		device = Device.TOUCH


static func label_of(action: StringName, for_device: Device) -> String:
	return str(KEYS[action][for_device])


func name_of(action: StringName) -> String:
	return ("el botón " if device == Device.TOUCH else "") + label_of(action, device)


func clear() -> void:
	_held.clear()
	_taps.clear()
	_touched.clear()
	_stick = Vector2.ZERO


func press_button(action: StringName) -> void:
	_touched[action] = true
	_taps[action] = true


func release_button(action: StringName) -> void:
	_touched.erase(action)


func set_stick(value: Vector2) -> void:
	_stick = value


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_use(Device.TOUCH)
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.4):
		_use(Device.PAD)
	elif event.device != InputEvent.DEVICE_ID_EMULATION and (event is InputEventKey or event is InputEventMouseButton or _is_real_move(event)):
		_use(Device.KEYBOARD)


func _is_real_move(event: InputEvent) -> bool:
	return event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length() > 3.0


func _use(next: Device) -> void:
	if device != next:
		device = next
		device_changed.emit(device)


func _unhandled_input(event: InputEvent) -> void:
	if not enabled or event.device == InputEvent.DEVICE_ID_EMULATION or event.is_echo():
		return
	if event is InputEventMouse:
		_aims_with_mouse = true
	elif event is InputEventKey and (event.is_action_pressed(&"fire") or event.is_action_pressed(&"special")):
		_aims_with_mouse = false   # J y K apuntan solos
	for action: StringName in HELD + TAPPED:
		if event.is_action_pressed(action):
			_held[action] = true
			_taps[action] = true


## Traduce la posición del ratón a la arena, que mide 640 × 360.
func track_mouse(at: Vector2) -> void:
	_mouse = at


## Lee los controles y olvida las pulsaciones sueltas.
func read(hero: Vector2) -> Sim.Controls:
	var c := Sim.Controls.new()
	c.move = _stick if _stick != Vector2.ZERO else Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down", 0.24)
	for action: StringName in HELD:
		if _held.get(action, false) and not Input.is_action_pressed(action):
			_held.erase(action)
		c.set(action, _taps.has(action) or _held.has(action) or _touched.has(action))
	for action: StringName in TAPPED:
		c.set(action, _taps.has(action))
	_taps.clear()
	if device == Device.PAD:
		var aim: Vector2 = Input.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down", 0.24)
		c.has_aim = aim != Vector2.ZERO
		c.aim = hero + Vector2(aim.x, aim.y * Geo.FLAT) * 90.0
	elif device == Device.KEYBOARD and _aims_with_mouse:
		c.has_aim = true
		c.aim = _mouse + Vector2(0, 13)
	return c


func rumble(strength: float, seconds: float) -> void:
	if not Save.data.options.rumble:
		return
	if device == Device.PAD:
		for pad: int in Input.get_connected_joypads():
			Input.start_joy_vibration(pad, strength * 0.7, strength, seconds)
	elif device == Device.TOUCH:
		Input.vibrate_handheld(int(seconds * 1000.0), strength)
