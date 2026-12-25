class_name HelpScreen
extends Screen
## Controles de teclado, mando o pantalla táctil.

const DESKTOP: Array[Array] = [
	["W A S D", "Moverte", "Palanca"], ["Clic izq.", "Combo o disparo hacia el cursor", "X"], ["Clic der.", "Onda perforante", "Y"], ["Espacio", "Esquivar. Atacar justo después embiste", "A"],
	["Q", "Pulso: empuja rivales y borra proyectiles", "B"], ["E", "Límite: más fuerza y velocidad mientras dure", "LB"], ["F", "Llama a tu compañero de clase", "RB"], ["R", "Definitiva al 100 % de carga", "RT"], ["Esc", "Pausa y lista de dones", "Start"],
]
const TOUCH: Array[Array] = [
	["Palanca", "Moverte"], ["Ataque", "Mantén pulsado para el combo o los disparos"], ["Especial", "Onda perforante"], ["Esquivar", "Impulso invulnerable. Atacar justo después embiste"], ["Pulso", "Empuja rivales y borra proyectiles"],
	["Límite", "Más fuerza y velocidad. Suéltalo antes de agotarlo"], ["Aliado", "Llama a tu compañero de clase"], ["Definitiva", "Daño masivo al 100 % de carga"],
]

@onready var _rows: GridContainer = %Rows
@onready var _note: Label = %Note


func _ready() -> void:
	link(%Back, &"close")


func show_for(touch: bool) -> void:
	for old: Node in _rows.get_children():
		old.queue_free()
	_rows.columns = 2 if touch else 3
	for row: Array in (TOUCH if touch else DESKTOP):
		_add_key(str(row[0]), 150)
		var text := Label.new()
		text.text = str(row[1])
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_rows.add_child(text)
		if row.size() > 2:
			_add_key(str(row[2]), 84)
	_note.text = "Apuntas solo al rival más cercano." if touch else "Sin ratón: J ataca y K lanza el especial, con apuntado automático. La columna derecha es para mando."


func _add_key(text: String, width: float) -> void:
	var box := PanelContainer.new()
	box.theme_type_variation = &"KeyBox"
	box.custom_minimum_size.x = width
	var label := Label.new()
	label.theme_type_variation = &"Key"
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)
	_rows.add_child(box)
