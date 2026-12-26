class_name PauseScreen
extends Screen
## Pausa: la técnica, el amuleto, el juramento, los tratos, los dones y los módulos que llevas, y qué hacer ahora.

@onready var _room: Label = %Room
@onready var _build: GridContainer = %Build
@onready var _scroll: Control = %Scroll
@onready var _empty: Label = %Empty
@onready var _save: Button = %SaveQuit


func _ready() -> void:
	for pair: Array in [[%Resume, &"resume"], [%Help, &"help"], [%Options, &"options"], [_save, &"home"], [%Quit, &"quit"]]:
		link(pair[0], pair[1])


func show_run(run: Run) -> void:
	_room.text = "SALA %d DE %d" % [run.room, GameData.ROUTE.size()]
	_save.visible = run.room > 1
	for old: Node in _build.get_children():
		old.queue_free()
	var t: TechniqueData = GameData.catalog.technique(run.arsenal.technique)
	if t:
		_add(t.icon, Palette.MINT, "Técnica: %s" % t.title, t.describe(run.arsenal.rank))
	if run.charm:
		var c: CharmData = GameData.catalog.charm(run.charm)
		_add(c.icon, c.color, "Amuleto: %s" % c.title, c.describe() + (" Ya ha actuado." if run.charm_used else ""))
	for d: Sim.Deal in run.deals:
		if d.left > 0:
			_add(d.price.icon, Color("ff8795"), "Trato: %s" % d.price.title, "%s Después: %s" % [d.price.describe(d.tier), d.gift.clause(d.tier)] + (" Queda 1 combate." if d.left == 1 else " Quedan %d combates." % d.left))
		else:
			_add(d.gift.icon, GameData.catalog.dealer.color, "Trato: %s" % d.gift.title, d.gift.describe(d.tier))
	for id: StringName in run.boons:
		var b: BoonData = GameData.catalog.boon(id)
		_add(GameData.catalog.boon_icon(b), GameData.catalog.boon_color(b), b.title, b.describe(run.boons[id]))
	for id: StringName in run.perks:
		var m: ModuleData = GameData.catalog.module(id)
		_add(m.icon if m.icon else m.id, Color("c4cdf0"), m.title, m.describe(run.style))
	for id: StringName in run.oath:
		var v: VowData = GameData.catalog.vow(id)
		_add(v.icon, Color("ff8795"), "Juramento: %s" % v.title, v.describe(run.oath[id]))
	_empty.visible = run.boons.is_empty() and run.perks.is_empty()
	_scroll.visible = _build.get_children().any(func(row: Node) -> bool: return not row.is_queued_for_deletion())


func _add(icon: StringName, tone: Color, title: String, text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	row.custom_minimum_size.x = 400
	var art := TextureRect.new()
	art.texture = Palette.icon(icon)
	art.modulate = tone
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.custom_minimum_size = Vector2(28, 28)
	art.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(art)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override(&"separation", 0)
	row.add_child(words)
	var name_label := Label.new()
	name_label.theme_type_variation = &"Strong"
	name_label.text = title
	name_label.add_theme_color_override(&"font_color", tone)
	words.add_child(name_label)
	var body := Label.new()
	body.theme_type_variation = &"Small"
	body.text = text
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(body)
	_build.add_child(row)
