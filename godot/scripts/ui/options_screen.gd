class_name OptionsScreen
extends Screen
## Volumen, temblor, destellos y demás. Cada cambio se aplica y se guarda al momento.

const NAMES: Array[Array] = [["music", "Música"], ["effects", "Efectos de sonido"], ["shake", "Temblor de cámara"], ["flashes", "Destellos en blanco"], ["rich", "Resplandor y reflejos"], ["cutins", "Planos de la definitiva"], ["rumble", "Vibración"], ["fullscreen", "Pantalla completa"], ["support", "Modo Apoyo"]]
const STEP: float = 0.25
const ROW: PackedScene = preload("res://scenes/ui/row_button.tscn")

var _rows: Dictionary[StringName, RowButton] = {}

@onready var _list: VBoxContainer = %List


func _ready() -> void:
	link(%Back, &"close")
	for pair: Array in NAMES:
		var id := StringName(str(pair[0]))
		var row: RowButton = ROW.instantiate()
		row.custom_minimum_size = Vector2(400, 64 if id == &"support" else 48)
		_list.add_child(row)
		row.setup(&"", Color.WHITE, str(pair[1]))
		row.pressed.connect(func() -> void: _change(id))
		_rows[id] = row
	first = _rows[&"music"]


func open() -> void:
	super()
	_refresh()


func _change(id: StringName) -> void:
	var o: Progress.Options = Save.data.options
	var value: Variant = o.get(id)
	if value is bool:
		o.set(id, not value)
	else:
		o.set(id, 0.0 if float(value) >= 1.0 else snappedf(float(value) + STEP, STEP))
	Save.store_options()
	if id == &"effects":
		Sound.play(&"hit_dash")
		Sound.play(&"coin")
	_refresh()


func _refresh() -> void:
	for id: StringName in _rows:
		var value: Variant = Save.data.options.get(id)
		if value is bool:
			_rows[id].set_value("Sí" if value else "No")
			if id == &"support":
				_rows[id].set_description("Un %d %% menos de daño. Sube con cada derrota." % roundi(Save.data.support_power() * 100.0))
		else:
			_rows[id].set_pips(roundi(float(value) / STEP), 4, Vector2(12, 20))
