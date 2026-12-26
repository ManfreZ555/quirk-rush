class_name OfferScreen
extends Screen
## Cartas para elegir: dones de un mentor, módulos, entreno, tratos o tienda.

signal picked(index: int)

const CARD: PackedScene = preload("res://scenes/ui/choice_card.tscn")
const SHOP_LINES: PackedStringArray = ["Todo es de primera mano. De la primera mano que lo encontró.", "Acepto créditos, tornillos y halagos.", "Si se rompe, no fui yo. Si funciona, sí."]
const SHOP_COLOR := Color("6fe3ff")
const MODULE_COLOR := Color("ff9f6b")

var _cards: Array[ChoiceCard] = []

@onready var _speech: Speech = %Speech
@onready var _plain: Control = %Plain
@onready var _kind: Label = %Kind
@onready var _caption: Label = %Caption
@onready var _row: HBoxContainer = %Cards
@onready var _shop: Control = %Shop
@onready var _wallet: Label = %Wallet


func _ready() -> void:
	link(%Leave, &"leave")


func show_offer(run: Run, fresh: bool = true) -> void:
	var o: Sim.Offer = run.offer
	var catalog: Catalog = GameData.catalog
	_speech.visible = o.kind == &"boon" or o.kind == &"shop" or o.kind == &"deal"
	_plain.visible = not _speech.visible
	_shop.visible = o.kind == &"shop"
	_wallet.text = "Tienes %d créditos" % run.credits
	match o.kind:
		&"shop":
			if o.line.is_empty():
				o.line = SHOP_LINES[randi() % SHOP_LINES.size()]
			_speech.say(&"chatarra", "Don Chatarra", "Tienda", SHOP_COLOR, o.line)
		&"module":
			_kind.text = "TALLER"
			_caption.text = "ELIGE UN MÓDULO"
		&"training":
			_kind.text = "ENTRENO"
			_caption.text = "MEJORA UN DON"
		_:
			var m: MentorData = catalog.dealer if o.kind == &"deal" else catalog.mentor(o.mentor)
			_speech.say(m.id, m.title, m.tag, m.color, o.line)
	_fill(run, o, fresh)


func _fill(run: Run, o: Sim.Offer, fresh: bool) -> void:
	for card: ChoiceCard in _cards:
		_row.remove_child(card)
		card.queue_free()
	_cards.clear()
	for i: int in o.choices.size():
		var card: ChoiceCard = CARD.instantiate()
		_row.add_child(card)
		_cards.append(card)
		_describe(card, i, o.choices[i], run, o)
		card.pressed.connect(func() -> void: picked.emit(i))
	first = _cards[0]
	if fresh:
		await get_tree().process_frame
		for i: int in _cards.size():
			_cards[i].deal(i)


func _describe(card: ChoiceCard, i: int, c: Sim.Choice, run: Run, o: Sim.Offer) -> void:
	if c.boon:
		var b: BoonData = c.boon
		var tone: Color = Catalog.DUO_COLOR if b.is_duo() else Catalog.RARITY_COLORS[c.tier]
		var tag: String = Catalog.DUO_NAME if b.is_duo() else "%s · %s" % [Catalog.RARITY_NAMES[c.tier], Catalog.SLOT_NAMES[b.slot]]
		card.setup(i, tag, GameData.catalog.boon_icon(b), b.title, b.describe(c.tier), tone, GameData.catalog.boon_color(b))
		var old: BoonData = run.slot_owner(b.slot, b.id) if o.kind == &"boon" else null
		if old:
			card.set_note("Reemplaza %s" % old.title)
		elif c.from_tier >= 0:
			card.set_note("Ahora: %s%s" % [b.value_text(c.from_tier), " s" if b.in_seconds else ""])
	elif c.deal:
		var d: Sim.Deal = c.deal
		card.setup(i, "Trato · %s" % Catalog.RARITY_NAMES[c.tier], d.gift.icon, d.gift.title, d.gift.describe(c.tier), Catalog.RARITY_COLORS[c.tier], GameData.catalog.dealer.color)
		card.set_toll("Antes, durante %d combates: %s" % [d.left, d.price.clause(c.tier)])
	elif c.module:
		card.setup(i, "Módulo", c.module.icon if c.module.icon else c.module.id, c.module.title, c.module.describe(run.style), MODULE_COLOR, MODULE_COLOR)
	else:
		card.setup(i, "", c.icon, c.title, c.text, SHOP_COLOR, SHOP_COLOR)
		card.set_price(c.cost, run.credits >= c.cost, c.sold)


func refuse(index: int) -> void:
	_cards[index].refuse()


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if not is_visible_in_tree():
		return
	for i: int in _cards.size():
		if event.is_action_pressed(StringName("pick_%d" % (i + 1))):
			get_viewport().set_input_as_handled()
			picked.emit(i)
			return
	if event is InputEventMouseButton and event.is_pressed():
		_speech.skip()
