class_name Main
extends Control
## Director del juego: qué pantalla toca, el reloj de la partida y quién escucha a quién.
## Las piezas de abajo avisan con señales; solo este nodo las conecta entre sí.

enum View { HOME, BASE, HELP, OPTIONS, PLAYING, OFFER, PAUSE, END }

const HOLD: Dictionary[StringName, float] = {&"won": 1.3, &"lost": 0.9, &"offer": 0.22}
const RUMBLE: Dictionary[StringName, Vector2] = {
	&"hurt": Vector2(0.8, 0.11), &"ult": Vector2(1.0, 0.26), &"strain": Vector2(0.9, 0.2), &"guardbreak": Vector2(0.5, 0.06), &"counter": Vector2(0.6, 0.07),
	&"control": Vector2(0.7, 0.12), &"rage": Vector2(0.8, 0.22), &"yield": Vector2(1.0, 0.26), &"over": Vector2(0.5, 0.06),
}
const CROSSHAIR: Texture2D = preload("res://assets/ui/crosshair.png")

var _run: Run = null
var _view: View = View.HOME
var _came_from: View = View.HOME
var _waiting: bool = true          ## La partida espera la primera pulsación.
var _hold: float = 0.0             ## Pausa breve antes de cambiar de pantalla.
var _held_events: Array[Sim.Event] = []
var _saved_room: int = 0
var _guide := StageGuide.new()

@onready var _home: HomeScreen = %Home
@onready var _base: BaseScreen = %Base
@onready var _help: HelpScreen = %Help
@onready var _options: OptionsScreen = %Options
@onready var _offer: OfferScreen = %Offer
@onready var _pause: PauseScreen = %Pause
@onready var _end: EndScreen = %End
@onready var _level: Control = %Level
@onready var _arena: Arena = %Arena
@onready var _hud: Hud = %Hud
@onready var _cutin: Cutin = %Cutin
@onready var _dim: Control = %Dim
@onready var _hands: PlayerInput = %Input
@onready var _sound_button: Button = %SoundButton
@onready var _pause_button: Button = %PauseButton


func _ready() -> void:
	for screen: Screen in [_home, _base, _help, _options, _offer, _pause, _end]:
		screen.chosen.connect(_on_chosen)
	_offer.picked.connect(_on_picked)
	_hud.action_pressed.connect(_hands.press_button)
	_hud.action_released.connect(_hands.release_button)
	_hud.stick_moved.connect(_hands.set_stick)
	_cutin.finished.connect(_on_cutin_finished)
	_arena.crowd_cheered.connect(Sound.play.bind(&"crowd"))
	_arena.boss_landed.connect(Sound.play.bind(&"hit_power"))
	_hands.device_changed.connect(_on_device_changed)
	_sound_button.pressed.connect(_toggle_sound)
	(%FullButton as Button).pressed.connect(_toggle_fullscreen)
	_pause_button.pressed.connect(_ask_pause)
	Save.options_changed.connect(_apply_options)
	_apply_options()
	_on_device_changed.call_deferred(_hands.device)
	_go(View.HOME)


func _exit_tree() -> void:
	_drop_run()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if is_node_ready() and _view == View.PLAYING and not _waiting:
			_ask_pause()


# ---------- reloj ----------

func _physics_process(delta: float) -> void:
	if not _is_running():
		return
	var controls: Sim.Controls = _hands.read(_run.hero.pos)
	if _waiting:
		if not _has_intent(controls):
			if _run.stage == &"enter" and _run.stage_time + delta < Run.ENTER_TIME:
				_run.step(delta, Sim.Controls.new())   # se abre el telón y la sala espera a quien juega
			return
		_waiting = false
		_hud.clear_notice()
	_run.step(delta, controls)
	if _run.phase != &"playing":
		_hold = HOLD[_run.phase]
		if _run.phase != &"offer":
			_finish(false)


func _process(delta: float) -> void:
	if _view != View.PLAYING or not _run:
		return
	_hands.track_mouse(_arena.get_local_mouse_position() * 640.0 / _arena.size.x)
	if _cutin.is_playing():   # el mundo se detiene durante el plano
		_arena.sync([], 0.0)
		return
	if _hold > 0.0:
		_hold -= delta
		if _hold <= 0.0:
			_hold = 0.0
			_leave_field()
			return
	elif not _waiting:
		_announce_stage()
	var events: Array[Sim.Event] = _run.events.duplicate()
	_run.events.clear()
	_hud.sync(_run, _hands.device, delta)
	if Save.data.options.cutins and events.any(func(e: Sim.Event) -> bool: return e.kind == &"ult"):
		_held_events = events
		_cutin.play_ultimate(_run.hero_id)
		Sound.play(&"over")
		return
	_feel(events)
	_arena.sync(events, delta)


func _is_running() -> bool:
	return _view == View.PLAYING and _run and _hold <= 0.0 and not _cutin.is_playing()


func _has_intent(c: Sim.Controls) -> bool:
	return c.move != Vector2.ZERO or c.fire or c.special or c.dash or c.shock


## Sonido, vibración y sacudida de los avisos que llegan a la pantalla.
func _feel(events: Array[Sim.Event]) -> void:
	Sound.play_events(events)
	for e: Sim.Event in events:
		if RUMBLE.has(e.kind):
			_hands.rumble(RUMBLE[e.kind].x, RUMBLE[e.kind].y)
		if e.kind == &"hurt" or e.kind == &"strain" or e.kind == &"overtime":
			_hud.jolt()


func _on_cutin_finished() -> void:
	var events: Array[Sim.Event] = _held_events
	_held_events = []
	_feel(events)
	_arena.sync(events, 0.0)


func _announce_stage() -> void:
	if _run.stage == &"enter" and _run.room > 1 and _run.room != _saved_room:
		_saved_room = _run.room
		Save.data.run = _run.snapshot()
		Save.store()
	var n: StageGuide.Notice = _guide.next(_run, Save.data, _hands)
	if not n:
		return
	if n.duel and Save.data.options.cutins:
		_cutin.play_duel(_run.hero_id, _run.rival_id)
		Sound.play(&"crowd")
	elif n.big:
		_hud.banner.announce(n.title, n.text, n.tone, n.seconds)
	else:
		_hud.notify(n.title, n.text, n.seconds, n.tone)


# ---------- partidas ----------

func _start(saved: Dictionary = {}) -> void:
	_drop_run()
	var resumed: bool = false
	if not saved.is_empty():
		_run = Run.resume(saved)
		resumed = _run != null
		if not resumed:
			Log.warn("La partida guardada no se pudo recuperar.")
	if not resumed:
		var p: Progress = Save.data
		_run = Run.create(p.style, p.levels, p.oath, p.met, p.ally, null, p.charm)
		_run.equip(p.technique_for(p.style), p.technique_rank(p.technique_for(p.style)))
		p.run = {}
		Save.store()
	_apply_support()
	_waiting = true
	_hold = 0.0
	_saved_room = _run.room
	_guide.reset(_run)
	_arena.costume = Save.data.costume
	_arena.open(_run)
	_hud.open(_run)
	_go(View.PLAYING)
	var hint: String = ["WASD para moverte, clic para atacar, Espacio para esquivar", "Mueve la palanca o pulsa X", "Mueve la palanca o pulsa Ataque"][_hands.device]
	_hud.notify("Sigues donde lo dejaste" if resumed else "¡Prepárate!", hint, 9999.0)
	Sound.play(&"hit_power")


func _drop_run() -> void:
	_cutin.stop()
	_held_events.clear()
	if _run:
		_run.dispose()
		_run = null


func _finish(quit: bool) -> void:
	var summary: Career.Summary = Career.finish(Save.data, _run, quit)
	Save.store()
	_end.show_summary(summary, Save.data.runs, _run.style, Save.data.costume)


## La pausa breve ha terminado: toca oferta o pantalla final.
func _leave_field() -> void:
	if _run.phase == &"offer":
		_offer.show_offer(_run)
		_go(View.OFFER)
	else:
		if _run.phase == &"won":
			Sound.play(&"hit_power")
		_go(View.END)


func _on_picked(index: int) -> void:
	var offer: Sim.Offer = _run.offer
	if index >= offer.choices.size():
		return
	var c: Sim.Choice = offer.choices[index]
	var tone: Color = GameData.catalog.boon_color(c.boon) if c.boon else OfferScreen.MODULE_COLOR if c.module else GameData.catalog.dealer.color if c.deal else OfferScreen.SHOP_COLOR
	if not _run.choose(index):
		_offer.refuse(index)
		Sound.play(&"no")
		return
	Save.data.met = PackedStringArray(_run.met.keys())
	Save.store()
	Sound.play(&"good")
	if _run.phase == &"offer":
		_offer.show_offer(_run, _run.offer != offer)
		return
	_run.event(&"enter", _run.hero.pos).color = tone
	_go(View.PLAYING)


# ---------- pantallas ----------

func _go(next: View) -> void:
	if next == View.HELP or next == View.OPTIONS:
		if _view != View.HELP and _view != View.OPTIONS:
			_came_from = _view
	_view = next
	_hands.enabled = next == View.PLAYING
	_hud.release_touch()
	var over_run: bool = _run and (next == View.PLAYING or next == View.OFFER or next == View.PAUSE or next == View.END or ((next == View.HELP or next == View.OPTIONS) and _came_from == View.PAUSE))
	_level.visible = over_run
	_home.visible = not over_run
	_dim.visible = next != View.HOME and next != View.PLAYING
	_pause_button.visible = next == View.PLAYING
	var shown: Dictionary[View, Screen] = {View.BASE: _base, View.HELP: _help, View.OPTIONS: _options, View.OFFER: _offer, View.PAUSE: _pause, View.END: _end}
	for view: View in shown:
		if view == next:
			shown[view].open()
		else:
			shown[view].close()
	if next == View.HOME:
		_refresh_home()
	_home.show_menu(next == View.HOME)
	var focus: Control = get_viewport().gui_get_focus_owner()
	if focus:
		focus.release_focus()
	if _hands.device != PlayerInput.Device.TOUCH and next != View.OFFER and next != View.PLAYING:
		(_home if next == View.HOME else shown[next]).focus_first.call_deferred()
	Sound.play_music(next == View.PLAYING or next == View.OFFER, next == View.OFFER)
	if next == View.PLAYING:
		Input.set_custom_mouse_cursor(CROSSHAIR, Input.CURSOR_ARROW, Vector2(16, 16))
	else:
		Input.set_custom_mouse_cursor(null)


func _refresh_home() -> void:
	_home.refresh(not Save.data.run.is_empty(), _hands.device == PlayerInput.Device.TOUCH)


func _on_chosen(action: StringName) -> void:
	match action:
		&"play": _start()
		&"continue": _start(Save.data.run)
		&"resume": _go(View.PLAYING)
		&"base": _go(View.BASE)
		&"help":
			_help.show_for(_hands.device == PlayerInput.Device.TOUCH)
			_go(View.HELP)
		&"options": _go(View.OPTIONS)
		&"close": _go(_came_from)
		&"home":
			_drop_run()
			_go(View.HOME)
		&"quit":
			_finish(true)
			_go(View.END)
		&"leave":
			_run.close_offer()
			_go(View.PLAYING)
		&"exit": get_tree().quit()


func _ask_pause() -> void:
	if _view == View.PLAYING and _hold <= 0.0 and not _cutin.is_playing():
		_pause.show_run(_run)
		_go(View.PAUSE)


## Esc o Start: cada pantalla sabe a dónde vuelve.
func _go_back() -> void:
	match _view:
		View.PLAYING: _ask_pause()
		View.PAUSE: _go(View.PLAYING)
		View.HELP, View.OPTIONS: _go(_came_from)
		View.BASE:
			if not _base.step_back():
				_go(View.HOME)
		View.OFFER:
			if _run.offer.kind == &"shop":
				_on_chosen(&"leave")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"pause") or (_view != View.PLAYING and event.is_action_pressed(&"ui_cancel")):
		_go_back()
	elif event.is_action_pressed(&"mute"):
		_toggle_sound()
	elif event.is_action_pressed(&"fullscreen"):
		_toggle_fullscreen()
	else:
		return
	get_viewport().set_input_as_handled()


# ---------- ajustes ----------

func _on_device_changed(device: PlayerInput.Device) -> void:
	_hud.arrange(device)
	if _view == View.HOME:
		_refresh_home()
	_base.ally_key = PlayerInput.label_of(&"ally", device)
	_arena.set_limit_key("AHORA" if device == PlayerInput.Device.TOUCH else PlayerInput.label_of(&"over", device))


func _apply_options() -> void:
	var o: Progress.Options = Save.data.options
	_arena.shake_scale = o.shake
	_arena.allow_flashes = o.flashes
	_arena.rich = o.rich
	_apply_support()
	_sound_button.icon = Palette.icon(&"mute" if o.muted else &"sound")
	var mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN if o.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	var now: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	if (now == DisplayServer.WINDOW_MODE_FULLSCREEN) != o.fullscreen and not OS.has_feature("mobile"):
		DisplayServer.window_set_mode(mode)


## Se puede activar o quitar a mitad de una patrulla.
func _apply_support() -> void:
	if _run:
		_run.support = Save.data.support_power() if Save.data.options.support else 0.0


func _toggle_sound() -> void:
	Save.data.options.muted = not Save.data.options.muted
	Save.store_options()


func _toggle_fullscreen() -> void:
	Save.data.options.fullscreen = not Save.data.options.fullscreen
	Save.store_options()
