class_name BaseScreen
extends Screen
## La base: carné de héroe, estilo, técnica, amuleto, juramento, mejoras, misiones, trajes y aliados.

const ROW: PackedScene = preload("res://scenes/ui/row_button.tscn")
const MISSION: PackedScene = preload("res://scenes/ui/mission_row.tscn")
const SUIT: PackedScene = preload("res://scenes/ui/suit_card.tscn")
const MATE: PackedScene = preload("res://scenes/ui/mate_card.tscn")
const LOCKED := Color("77759a")
const QUIET := Color("8d8bb5")
const DANGER := Color("ff8795")
const PAGE_TABS: Dictionary[StringName, StringName] = {&"tecnicas": &"combate", &"amuletos": &"combate", &"juramento": &"combate"}   ## Páginas que se abren desde otra pestaña.
const BACK_FOCUS: Dictionary[StringName, StringName] = {&"tecnicas": &"TechniqueRow", &"amuletos": &"CharmRow", &"juramento": &"OathRow"}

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


func _ready() -> void:
	link(%Patrol, &"play")
	link(%Close, &"home")
	for tab: Button in _tabs.get_children():
		tab.pressed.connect(func() -> void: _open_tab(StringName(tab.name.to_lower())))


func open() -> void:
	super()
	_progress = Save.data
	Career.deal_missions(_progress)
	_refresh_card()
	_open_tab(PAGE_TABS.get(_tab, _tab))


func _open_tab(id: StringName) -> void:
	_tab = id
	for tab: Button in _tabs.get_children():
		tab.set_pressed_no_signal(StringName(tab.name.to_lower()) == PAGE_TABS.get(id, id))
	_rebuild()


## Entra en una página o vuelve de ella, y deja el foco donde toca.
func _turn_page(id: StringName) -> void:
	var from: StringName = _tab
	_open_tab(id)
	var next: Control = null
	if BACK_FOCUS.has(from):
		next = _page.get_node_or_null(NodePath(BACK_FOCUS[from])) as Control
	else:
		for group: Node in _page.get_children():
			if group is GridContainer or (group is VBoxContainer and group.get_child_count() > 1):
				next = group.get_child(0) as Control
				for row: Node in group.get_children():   # mejor la que ya llevas, si hay alguna
					if row is BaseButton and (row as BaseButton).button_pressed:
						next = row as Control
	if next:
		next.grab_focus()


func step_back() -> bool:
	if not PAGE_TABS.has(_tab):
		return false
	_turn_page(PAGE_TABS[_tab])
	return true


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
	var holder: int = -1   # índice del grupo que contiene el foco; -1 si está suelto en la página
	if focus and _page.is_ancestor_of(focus):
		spot = focus.get_index()
		if focus.get_parent() != _page:
			holder = focus.get_parent().get_index()
	for old: Node in _page.get_children():
		_page.remove_child(old)
		old.queue_free()
	match _tab:
		&"combate": _fill_styles()
		&"tecnicas": _fill_techniques()
		&"amuletos": _fill_charms()
		&"juramento": _fill_oath()
		&"mejoras": _fill_upgrades()
		&"misiones": _fill_missions()
		&"trajes": _fill_suits()
		&"aliados": _fill_allies()
	if spot >= 0:
		var group: Node = _page if holder < 0 else _page.get_child(mini(holder, _page.get_child_count() - 1))
		var next := group.get_child(mini(spot, group.get_child_count() - 1)) as Control
		if next and next.focus_mode != Control.FOCUS_NONE:
			next.grab_focus()


func _add_row(to: Node = _page) -> RowButton:
	var row: RowButton = ROW.instantiate()
	to.add_child(row)
	return row


func _add_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 8)
	grid.add_theme_constant_override(&"v_separation", 8)
	_page.add_child(grid)
	return grid


func _add_back() -> void:
	var row: RowButton = _add_row()
	row.name = &"Back"
	row.custom_minimum_size.y = 50
	row.setup(&"back", Palette.MINT, "Volver")
	row.pressed.connect(func() -> void: _turn_page.call_deferred(&"combate"))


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
	_add_technique_row()
	_add_charm_row()
	_add_oath_row()


func _add_technique_row() -> void:
	var row: RowButton = _add_row()
	row.name = &"TechniqueRow"
	row.custom_minimum_size.y = 72
	var t: TechniqueData = GameData.catalog.technique(_progress.technique_for(_progress.style))
	if t:
		row.setup(t.icon, Palette.MINT, "Técnica: %s" % t.title, "Rango %d de %d." % [_progress.technique_rank(t.id), t.max_rank()])
	else:
		row.setup(GameData.catalog.style(_progress.style).icon, QUIET, "Técnica clásica", "Hay otras tres maneras de pelear con este estilo.")
	row.set_value("Cambiar")
	row.pressed.connect(func() -> void: _turn_page.call_deferred(&"tecnicas"))


func _add_charm_row() -> void:
	var row: RowButton = _add_row()
	row.name = &"CharmRow"
	row.custom_minimum_size.y = 72
	var c: CharmData = GameData.catalog.charm(_progress.charm)
	if c:
		row.setup(c.icon, c.color, "Amuleto: %s" % c.title, c.describe())
	else:
		row.setup(&"star", QUIET, "Sin amuleto", "Elige uno para llevártelo a la patrulla.")
	row.set_value("Cambiar" if c else "Elegir")
	row.pressed.connect(func() -> void: _turn_page.call_deferred(&"amuletos"))


func _add_oath_row() -> void:
	var row: RowButton = _add_row()
	row.name = &"OathRow"
	row.custom_minimum_size.y = 72
	var open_oath: bool = Career.is_oath_open(_progress)
	var points: int = Oath.points(_progress.oath)
	row.setup(&"skull" if open_oath else &"lock", DANGER if points else QUIET, "Juramento de Héroe", "Vence al Titán para desbloquearlo." if not open_oath else _oath_prize(points) if points else "Añade condiciones a la patrulla y gana más.")
	row.set_value(str(points) if points else "")
	row.set_locked(not open_oath)
	row.pressed.connect(func() -> void:
		if open_oath:
			_turn_page.call_deferred(&"juramento")
		else:
			Sound.play(&"no"))


func _oath_prize(points: int) -> String:
	return "%d de peligro: núcleos +%d %%, seguidores +%d %%." % [points, roundi(points * Oath.CORES_PER_POINT * 100.0), roundi(points * Oath.FANS_PER_POINT * 100.0)]


func _fill_techniques() -> void:
	var style: StyleData = GameData.catalog.style(_progress.style)
	var worn: TechniqueData = GameData.catalog.technique(_progress.technique_for(style.id))
	_add_text("Cada técnica cambia cómo se pelea. Se mejoran con núcleos.")
	var list := VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 7)
	_page.add_child(list)
	var classic: RowButton = _add_row(list)
	classic.custom_minimum_size.y = 58
	classic.toggle_mode = true
	classic.set_pressed_no_signal(worn == null)
	classic.setup(style.icon, QUIET if worn else Color("ffd34c"), "Clásica", "%s, sin cambios." % style.title)
	classic.pressed.connect(func() -> void: _choose(true, func() -> void: _progress.technique_of.erase(String(style.id)), &"good"))
	for t: TechniqueData in GameData.catalog.techniques_of(style.id):
		_add_technique(list, t, t == worn)
	if worn and Career.technique_price(_progress, worn) >= 0:
		_add_training(worn)
	_add_back()


func _add_technique(to: Node, t: TechniqueData, worn: bool) -> void:
	var rank: int = _progress.technique_rank(t.id)
	var row: RowButton = _add_row(to)
	row.custom_minimum_size.y = 80
	row.toggle_mode = true
	row.set_pressed_no_signal(worn)
	row.setup(t.icon, Color("ffd34c") if worn else Palette.MINT if rank else QUIET, t.title, t.describe(rank))
	row.set_pips(rank, t.max_rank())
	if rank == 0:
		row.set_value(str(t.costs[0]), true)
		row.set_locked(_progress.cores < t.costs[0])
		row.pressed.connect(func() -> void: _choose(Career.train(_progress, t), func() -> void: pass, &"good"))
	else:
		row.pressed.connect(func() -> void: _choose(true, func() -> void: _progress.technique_of[String(t.style)] = String(t.id), &"good"))


func _add_training(t: TechniqueData) -> void:
	var rank: int = _progress.technique_rank(t.id)
	var price: int = Career.technique_price(_progress, t)
	var row: RowButton = _add_row()
	row.custom_minimum_size.y = 58
	row.setup(&"up", Palette.MINT, "Mejorar %s" % t.title, "Pasa del %d al %d." % [t.value(rank), t.value(rank + 1)])
	row.set_value(str(price), true)
	row.set_locked(_progress.cores < price)
	row.pressed.connect(func() -> void: _choose(Career.train(_progress, t), func() -> void: pass, &"good"))


func _fill_charms() -> void:
	_add_text("Solo puedes llevar uno. Púlsalo otra vez para quitártelo.")
	var grid: GridContainer = _add_grid()
	for c: CharmData in GameData.catalog.charms:
		var open_charm: bool = Career.is_charm_open(_progress, c)
		var worn: bool = _progress.charm == c.id
		var row: RowButton = _add_row(grid)
		row.custom_minimum_size = Vector2(292, 92)
		row.toggle_mode = true
		row.set_pressed_no_signal(worn)
		var how: String = "Llega con la licencia «%s»." % GameData.license_of(c.fans) if c.fans > 0 else c.lock_text
		row.setup(c.icon if open_charm else &"lock", c.color if open_charm else QUIET, c.title, c.describe() if open_charm else how)
		row.set_locked(not open_charm)
		row.pressed.connect(func() -> void: _choose(open_charm, func() -> void: _progress.charm = &"" if worn else c.id, &"off" if worn else &"good"))
	_add_back()


func _fill_oath() -> void:
	var points: int = Oath.points(_progress.oath)
	_add_text((_oath_prize(points) if points else "Pulsa una condición para subirla de rango; tras el último, se apaga.") + "\nRécord: %d de %d. Superarlo da %d núcleos por punto." % [_progress.oath_record, Oath.max_points(), Oath.RECORD_CORES])
	var grid: GridContainer = _add_grid()
	for v: VowData in GameData.catalog.vows:
		var rank: int = _progress.oath.get(v.id, 0)
		var row: RowButton = _add_row(grid)
		row.custom_minimum_size = Vector2(292, 92)
		row.setup(v.icon, DANGER if rank else QUIET, v.title, v.describe(rank))
		row.set_pips(rank, v.max_rank())
		row.set_value(str(v.points(rank)) if rank else "")
		row.pressed.connect(func() -> void: _choose(true, func() -> void: Oath.cycle(_progress.oath, v.id), &"over" if rank < v.max_rank() else &"off"))
	_add_back()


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
	var grid: GridContainer = _add_grid()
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
