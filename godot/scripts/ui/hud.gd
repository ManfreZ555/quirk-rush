class_name Hud
extends Control
## Datos de la partida en pantalla. Solo lee; nunca cambia las reglas.

signal action_pressed(action: StringName)
signal action_released(action: StringName)
signal stick_moved(direction: Vector2)

const SKILL_WIDTH := Vector2(92, 74)
const TOUCH_SIZE := Vector2(92, 92)
## Con el pulgar derecho: distancia de cada botón a la esquina de abajo.
const TOUCH_SPOTS: Dictionary[StringName, Vector2] = {
	&"fire": Vector2(-150, -190), &"special": Vector2(-258, -150), &"dash": Vector2(-150, -300), &"shock": Vector2(-258, -260), &"ult": Vector2(-366, -120), &"over": Vector2(-366, -230), &"ally": Vector2(-258, -370),
}

var _slots: Dictionary[StringName, SkillSlot] = {}
var _notice_left: float = 0.0
var _tray_key: String = "-"
var _ghost_hp: float = 0.0
var _rank: int = -1
var _touch: bool = false

@onready var banner: Banner = %Banner
@onready var _hp: Label = %Hp
@onready var _life: ProgressBar = %Life
@onready var _life_ghost: ProgressBar = %LifeGhost
@onready var _health: Control = %Health
@onready var _credits: Label = %Credits
@onready var _cores: Label = %Cores
@onready var _lives: Label = %Lives
@onready var _lives_icon: Control = %LivesIcon
@onready var _wave: Label = %Wave
@onready var _wave_extra: Label = %WaveExtra
@onready var _boss: Control = %Boss
@onready var _boss_name: Label = %BossName
@onready var _boss_life: ProgressBar = %BossLife
@onready var _flair: Control = %Flair
@onready var _flair_grade: Label = %Grade
@onready var _flair_bar: ProgressBar = %FlairBar
@onready var _tray: GridContainer = %Tray
@onready var _skills: Control = %Skills
@onready var _stick: TouchStick = %Stick
@onready var _notice: Control = %Notice
@onready var _notice_title: Label = %NoticeTitle
@onready var _notice_text: Label = %NoticeText
@onready var _danger: Control = %Danger


func _ready() -> void:
	for slot: SkillSlot in _skills.get_children():
		_slots[slot.action] = slot
		slot.pressed.connect(func(action: StringName) -> void: action_pressed.emit(action))
		slot.released.connect(func(action: StringName) -> void: action_released.emit(action))
	_skills.resized.connect(_place_slots)
	_stick.moved.connect(func(direction: Vector2) -> void: stick_moved.emit(direction))


func open(run: Run) -> void:
	var technique: TechniqueData = GameData.catalog.technique(run.arsenal.technique)
	_slots[&"fire"].icon = technique.icon if technique else GameData.catalog.style(run.style).icon
	var ally: AllyData = GameData.catalog.ally(run.ally)
	_slots[&"ally"].icon = ally.icon
	_slots[&"ally"].tone = ally.color
	_tray_key = "-"
	_ghost_hp = run.hero.hp
	banner.hide_now()
	_notice.visible = false


## Coloca los botones para el pulgar o en fila, según el aparato.
func arrange(device: PlayerInput.Device) -> void:
	_touch = device == PlayerInput.Device.TOUCH
	_stick.visible = _touch
	_place_slots()


func _place_slots() -> void:
	var i: int = 0
	var step: float = SKILL_WIDTH.x + 10.0
	var margin := Vector2(clampf(get_viewport_rect().size.x - get_global_rect().end.x, 0.0, 130.0), 0.0)   # en pantallas anchas, fuera de la arena
	for action: StringName in _slots:
		var slot: SkillSlot = _slots[action]
		slot.size = TOUCH_SIZE if _touch else SKILL_WIDTH
		slot.position = _skills.size + margin + TOUCH_SPOTS[action] if _touch else Vector2((_skills.size.x - step * _slots.size() + 10.0) / 2.0 + i * step, _skills.size.y - SKILL_WIDTH.y - 8.0)
		i += 1


func release_touch() -> void:
	_stick.reset()


func notify(title: String, text: String = "", seconds: float = 1.3, tone: Color = Color("17ffda")) -> void:
	_notice_title.text = title.to_upper()
	_notice_title.add_theme_color_override(&"font_color", tone)
	_notice_text.text = text
	_notice_text.visible = not text.is_empty()
	_notice.visible = true
	_notice_left = seconds


func clear_notice() -> void:
	_notice.visible = false


## Un golpe recibido sacude la barra de vida.
func jolt() -> void:
	_health.offset_transform_enabled = true
	var tween: Tween = create_tween()
	for at: Vector2 in [Vector2(-6, 3), Vector2(6, -3), Vector2(-3, 1), Vector2.ZERO]:
		tween.tween_property(_health, ^"offset_transform_position", at, 0.05)


func sync(run: Run, device: PlayerInput.Device, dt: float) -> void:
	_show_health(run.hero, dt)
	_credits.text = str(run.credits)
	_cores.text = str(run.cores_won)
	_lives.text = "×%d" % run.hero.lives
	_lives.visible = run.hero.lives > 0
	_lives_icon.visible = _lives.visible
	_wave.text = "SALA %02d / %d" % [run.room, GameData.ROUTE.size()]
	_wave_extra.text = " · " + _room_detail(run) + _clock_text(run)
	_wave_extra.modulate = Color("ff5b74") if run.stage == &"fight" and run.time_left < 10.0 else Color.WHITE
	var ratio: float = run.boss_ratio() if run.stage == &"fight" or run.stage == &"enter" else -1.0
	_boss.visible = ratio >= 0.0
	if _boss.visible:
		_boss_name.text = run.boss_name
		_boss_life.value = ratio
	_show_flair(run)
	_show_skills(run, device)
	_show_tray(run)
	if _notice.visible:
		_notice_left -= dt
		if _notice_left <= 0.0:
			_notice.visible = false


func _show_health(h: Hero, dt: float) -> void:
	_hp.text = "%d / %d" % [h.hp, h.max_hp]
	var low: bool = h.hp <= h.max_hp * 0.28
	_life.max_value = h.max_hp
	_life.value = h.hp
	_life.theme_type_variation = &"FoeBar" if low else &"LifeBar"
	_ghost_hp = maxf(h.hp, _ghost_hp - h.max_hp * dt * 0.5)
	_life_ghost.max_value = h.max_hp
	_life_ghost.value = _ghost_hp
	_danger.visible = low and h.hp > 0
	_danger.modulate.a = 0.65 + sin(Time.get_ticks_msec() * 0.008) * 0.35


func _room_detail(run: Run) -> String:
	if run.stage != &"fight" or run.type != &"fight":
		return GameData.ZONE_NAMES[run.zone]
	if run.rescue:
		var free: int = run.civils.filter(func(c: Sim.Civil) -> bool: return c.state != &"trapped").size()
		if free < run.civils.size():
			return "CIVILES %d/%d · %d s" % [free, run.civils.size(), maxi(0, ceili(run.rescue_time))]
	return "%d/%d" % [run.total - run.remaining, run.total]


## Lo que queda del Contrarreloj, si lo has jurado.
func _clock_text(run: Run) -> String:
	if run.stage != &"fight" or run.time_left == INF:
		return ""
	return " · límite %d s" % maxi(0, ceili(run.time_left)) if run.time_left > 0.0 else " · ¡TIEMPO!"


func _show_flair(run: Run) -> void:
	_flair.visible = run.stage == &"fight" and run.flair > 4.0
	if not _flair.visible:
		_rank = -1
		return
	if run.rank != _rank:
		_rank = run.rank
		_flair_grade.text = GameData.FLAIR_NAMES[_rank]
		_flair_grade.modulate = GameData.FLAIR_COLORS[_rank]
		_flair_grade.offset_transform_enabled = true
		_flair_grade.offset_transform_scale = Vector2(1.9, 1.9)
		create_tween().tween_property(_flair_grade, ^"offset_transform_scale", Vector2.ONE, 0.28)
	var from: float = GameData.FLAIR_AT[_rank]
	var to: float = GameData.FLAIR_AT[_rank + 1] if _rank + 1 < GameData.FLAIR_AT.size() else 100.0
	_flair_bar.value = (run.flair - from) / (to - from)


func _show_skills(run: Run, device: PlayerInput.Device) -> void:
	var h: Hero = run.hero
	for action: StringName in _slots:
		var left: float = 0.0
		var text: String = ""
		var on: bool = false
		var key: String = PlayerInput.label_of(action, device)
		match action:
			&"ult":
				left = 1.0 - h.charge / 100.0
				text = "%d%%" % int(h.charge) if left > 0.0 else ""
			&"over":
				left = 1.0 - h.limit / 100.0
				on = h.over
				text = "%.1f" % h.strain if h.strain > 0.0 else "%d%%" % int(h.limit) if h.limit < 35.0 and not h.over else ""
			&"dash":
				left = 0.0 if h.dashes > 0 else h.cd_dash / run.dash_time
				text = "%.1f" % h.cd_dash if left > 0.0 else ""
				if h.max_dashes > 1:
					key += " ×%d" % h.dashes
			&"ally":
				left = run.call_wait / run.call_time
				on = run.helper != null
				text = str(ceili(run.call_wait)) if left > 0.0 else ""
			&"special":
				left = h.cd_special / h.max_special
				text = "%.1f" % h.cd_special if left > 0.0 else ""
			&"shock":
				left = h.cd_shock / h.max_shock
				text = "%.1f" % h.cd_shock if left > 0.0 else ""
		_slots[action].show_state(left, text, key, on)


func _show_tray(run: Run) -> void:
	var key: String = str(run.boons) + str(run.perks.keys()) + str(run.charm_used) + str(run.deals.map(func(d: Sim.Deal) -> int: return d.left))
	if key == _tray_key:
		return
	_tray_key = key
	for old: Node in _tray.get_children():
		old.queue_free()
	for slot: SkillSlot in _slots.values():
		slot.blessing = Color(0, 0, 0, 0)
	if run.charm:
		var c: CharmData = GameData.catalog.charm(run.charm)
		_add_token(c.icon, Color(c.color, 0.45) if run.charm_used else c.color, Color(0, 0, 0, 0), c.title)
	for d: Sim.Deal in run.deals:   # en curso enseña lo que pagas y las salas que quedan
		var half: ClauseData = d.price if d.left > 0 else d.gift
		_add_token(half.icon, Color("ff8795") if d.left > 0 else GameData.catalog.dealer.color, Color(0, 0, 0, 0), half.title, d.left)
	for id: StringName in run.boons:
		var b: BoonData = GameData.catalog.boon(id)
		var tone: Color = GameData.catalog.boon_color(b)
		_add_token(GameData.catalog.boon_icon(b), tone, Catalog.DUO_COLOR if b.is_duo() else Catalog.RARITY_COLORS[run.boons[id]], b.title)
		var action: StringName = {"attack": &"fire", "special": &"special", "dash": &"dash", "shock": &"shock"}.get(b.slot, &"")
		if _slots.has(action):
			_slots[action].blessing = tone
	for id: StringName in run.perks:
		var m: ModuleData = GameData.catalog.module(id)
		_add_token(m.icon if m.icon else m.id, Color("c4cdf0"), Color(0, 0, 0, 0), m.title)


func _add_token(icon: StringName, tone: Color, rarity: Color, title: String, count: int = 0) -> void:
	var token := Control.new()
	token.custom_minimum_size = Vector2(34, 34)
	token.tooltip_text = title
	token.draw.connect(func() -> void:
		token.draw_rect(Rect2(0, 0, 34, 34), tone)
		token.draw_rect(Rect2(2, 2, 30, 30), Color("0d0b27"))
		token.draw_texture_rect_region(Palette.icons, Rect2(6, 6, 22, 22), Palette.icon_region(icon), tone)
		if rarity.a > 0.0:
			token.draw_rect(Rect2(25, 25, 9, 9), rarity)
		if count > 0:
			token.draw_rect(Rect2(19, 17, 15, 17), tone)
			token.draw_string(Palette.title_font, Vector2(19, 31), str(count), HORIZONTAL_ALIGNMENT_CENTER, 15, 18, Color("0d0b27")))
	token.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tray.add_child(token)
