class_name BaseScreen
extends Screen
## La base: carné de héroe, estilo, amenaza, mejoras, misiones, trajes y aliados.

const ROW: PackedScene = preload("res://scenes/ui/row_button.tscn")
const MISSION: PackedScene = preload("res://scenes/ui/mission_row.tscn")
const SUIT: PackedScene = preload("res://scenes/ui/suit_card.tscn")
const MATE: PackedScene = preload("res://scenes/ui/mate_card.tscn")
const LOCKED := Color("77759a")
const QUIET := Color("8d8bb5")

var ally_key: String = "F"

var _tab: StringName = &"combate"
var _progress: Progress

@onready var _doll: Doll = %Doll
@onready var _name: Label = %HeroName
@onready var _license: Label = %License
@onready var _place: Label = %Place
@onready var _fans_bar: ProgressBar = %FansBar
@onready var _fans: Label = %Fans
@onready var _cores: Label = %Cores
@onready var _tabs: HBoxContainer = %Tabs
@onready var _page: VBoxContainer = %Page
@onready var _threat: Control = %Threat
@onready var _threat_value: Label = %ThreatValue
@onready var _threat_text: Label = %ThreatText
@onready var _less: Button = %Less
@onready var _more: Button = %More


func _ready() -> void:
	link(%Patrol, &"play")
	link(%Close, &"home")
	for tab: Button in _tabs.get_children():
		tab.pressed.connect(func() -> void: _open_tab(StringName(tab.name.to_lower())))
	_less.pressed.connect(func() -> void: _change_threat(-1))
	_more.pressed.connect(func() -> void: _change_threat(1))


func open() -> void:
	super()
	_progress = Save.data
	Career.deal_missions(_progress)
	_refresh_card()
	_open_tab(_tab)


func _open_tab(id: StringName) -> void:
	_tab = id
	for tab: Button in _tabs.get_children():
		tab.set_pressed_no_signal(StringName(tab.name.to_lower()) == id)
	_rebuild()


func _refresh_card() -> void:
	var p: Progress = _progress
	var hero: HeroData = GameData.catalog.hero(GameData.catalog.style(p.style).hero)
	_doll.show_hero(p.style, p.costume)
	_name.text = hero.title.to_upper()
	_name.add_theme_color_override(&"font_color", hero.color)
	_license.text = GameData.license_of(p.fans)
	_place.text = "N.º %d del ranking de héroes" % GameData.position_of(p.fans)
	var level: int = GameData.license_level(p.fans)
	var top: bool = level + 1 >= GameData.LICENSE_FANS.size()
	_fans_bar.min_value = GameData.LICENSE_FANS[level]
	_fans_bar.max_value = p.fans if top else GameData.LICENSE_FANS[level + 1]
	_fans_bar.value = p.fans
	_fans.text = "%d seguidores" % p.fans if top else "%d seguidores · %d para %s" % [p.fans, GameData.LICENSE_FANS[level + 1], GameData.LICENSE_NAMES[level + 1]]
	_cores.text = str(p.cores)


## Vuelve a montar la pestaña y deja el foco donde estaba.
func _rebuild() -> void:
	var focus: Control = get_viewport().gui_get_focus_owner()
	var spot: int = -1
	var holder: Node = null
	if focus and _page.is_ancestor_of(focus):
		holder = focus.get_parent()
		spot = focus.get_index()
	for old: Node in _page.get_children():
		_page.remove_child(old)
		old.queue_free()
	_threat.visible = _tab == &"combate"
	match _tab:
		&"combate": _fill_styles()
		&"mejoras": _fill_upgrades()
		&"misiones": _fill_missions()
		&"trajes": _fill_suits()
		&"aliados": _fill_allies()
	if spot >= 0:
		var group: Node = _page if holder == _page else _page.get_child(_page.get_child_count() - 1)
		var next := group.get_child(mini(spot, group.get_child_count() - 1)) as Control
		if next and next.focus_mode != Control.FOCUS_NONE:
			next.grab_focus()


func _add_row() -> RowButton:
	var row: RowButton = ROW.instantiate()
	_page.add_child(row)
	return row


func _add_text(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_page.add_child(label)


func _fill_styles() -> void:
	for s: StyleData in GameData.catalog.styles:
		var open_style: bool = Career.is_style_open(_progress, s.id)
		var chosen_style: bool = _progress.style == s.id
		var row: RowButton = _add_row()
		row.custom_minimum_size.y = 80
		row.toggle_mode = true
		row.set_pressed_no_signal(chosen_style)
		row.setup(s.icon if open_style else &"lock", Color("ffd34c") if chosen_style else QUIET, s.title, s.text if open_style else s.lock_text)
		row.set_locked(not open_style)
		row.pressed.connect(func() -> void: _choose(open_style, func() -> void: _progress.style = s.id, &""))
	var t: int = _progress.threat
	_threat_value.text = str(t)
	_less.disabled = t == 0
	_more.disabled = t >= _progress.max_threat
	_threat_text.text = "Rivales +%d %% de vida y daño. Núcleos +%d %%." % [t * 20, t * 20] if t > 0 else "Dificultad normal." if _progress.max_threat > 0 else "Vence al Titán para desbloquear el nivel 1."


func _fill_upgrades() -> void:
	for u: UpgradeData in GameData.catalog.upgrades:
		var price: int = Career.price_of(_progress, u)
		var row: RowButton = _add_row()
		row.custom_minimum_size.y = 62
		row.setup(u.icon, Palette.MINT, u.title, u.text)
		row.set_pips(_progress.level_of(u.id), u.costs.size())
		row.set_value("MÁX." if price < 0 else str(price), price >= 0)
		row.set_locked(price > _progress.cores)
		row.pressed.connect(func() -> void: _choose(Career.buy(_progress, u), func() -> void: pass, &"good"))


func _fill_missions() -> void:
	_add_text("El progreso se conserva entre partidas. Al cumplir una, llega otra.")
	for m: Progress.Mission in _progress.missions:
		var row: MissionRow = MISSION.instantiate()
		_page.add_child(row)
		row.setup(m.id, m.count)
	_add_text("Misiones cumplidas: %d" % _progress.missions_done)


func _fill_suits() -> void:
	_add_text("Los ganas al subir de licencia. Solo cambian el aspecto.")
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	_page.add_child(row)
	for c: CostumeData in GameData.catalog.costumes:
		var card: DollCard = SUIT.instantiate()
		row.add_child(card)
		var open_suit: bool = _progress.fans >= c.fans
		var worn: bool = _progress.costume == c.id
		card.setup(c.title, "Puesto" if worn else "Ponértelo" if open_suit else GameData.license_of(c.fans), "", c.color, worn, not open_suit)
		card.doll.show_hero(_progress.style, c.id, Doll.Mood.IDLE)
		card.pressed.connect(func() -> void: _choose(open_suit, func() -> void: _progress.costume = c.id, &"good"))


func _fill_allies() -> void:
	_add_text("Un compañero de clase acude cuando lo llamas con %s. Se recarga en %d s de combate." % [ally_key, int(GameData.CALL_TIME)])
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 8)
	grid.add_theme_constant_override(&"v_separation", 8)
	_page.add_child(grid)
	for a: AllyData in GameData.catalog.allies:
		var card: DollCard = MATE.instantiate()
		grid.add_child(card)
		var open_ally: bool = _progress.fans >= a.fans
		card.setup(a.title, a.tag if open_ally else "Llega con la licencia «%s»" % GameData.license_of(a.fans), a.text, a.color, _progress.ally == a.id, not open_ally)
		card.doll.show_ally(a.id)
		card.pressed.connect(func() -> void: _choose(open_ally, func() -> void: _progress.ally = a.id, &"good"))


func _choose(allowed: bool, apply: Callable, sound: StringName) -> void:
	if allowed:
		apply.call()
		Save.store()
		_refresh_card()
		if not sound.is_empty():
			Sound.play(sound)
	else:
		Sound.play(&"no")
	_rebuild.call_deferred()


func _change_threat(step: int) -> void:
	_progress.threat = clampi(_progress.threat + step, 0, _progress.max_threat)
	Save.store()
	_rebuild.call_deferred()
