class_name MissionRow
extends PanelContainer
## Una misión con su progreso y su premio.

@onready var _icon: TextureRect = %Icon
@onready var _text: Label = %Text
@onready var _bar: ProgressBar = %Bar
@onready var _count: Label = %Count
@onready var _prize: Label = %Prize


func setup(id: StringName, count: int, done: bool = false) -> void:
	var m: MissionData = GameData.catalog.mission(id)
	_icon.texture = Palette.icon(&"star" if done else &"cup")
	_icon.modulate = Palette.GOLD if done else Color("8d8bb5")
	_text.text = m.text
	_bar.max_value = m.goal
	_bar.value = count
	_count.text = "%d/%d" % [mini(count, m.goal), m.goal]
	_prize.text = str(m.cores)
