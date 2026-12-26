class_name EndScreen
extends Screen
## Final de partida: la portada del periódico, los números y las misiones.

const MISSION: PackedScene = preload("res://scenes/ui/mission_row.tscn")

@onready var _doll: Doll = %Doll
@onready var _issue: Label = %Issue
@onready var _headline: Label = %Headline
@onready var _story: Label = %Story
@onready var _verdict: Label = %Verdict
@onready var _room: Label = %Room
@onready var _kills: Label = %Kills
@onready var _time: Label = %Time
@onready var _cores: Label = %Cores
@onready var _fans: Label = %Fans
@onready var _news: Label = %News
@onready var _missions: VBoxContainer = %Missions


func _ready() -> void:
	link(%Again, &"play")
	link(%Base, &"base")
	link(%Home, &"home")


func show_summary(s: Career.Summary, issue: int, style: StringName, costume: StringName) -> void:
	var words: PackedStringArray = Career.headline(s)
	_issue.text = "Edición n.º %d" % issue
	_headline.text = words[0]
	_story.text = words[1]
	_doll.show_hero(style, costume, Doll.Mood.WON if s.won else Doll.Mood.LOST)
	_verdict.text = "¡VICTORIA!" if s.won else "RETIRADA" if s.quit else "DERROTA"
	_verdict.add_theme_color_override(&"font_color", Color("ffe27a") if s.won else Color("ff8795"))
	_room.text = str(s.room)
	_time.text = "%d:%02d" % [int(s.time / 60.0), int(s.time) % 60]
	_count_up(_kills, s.kills, "")
	_count_up(_cores, s.cores, "+")
	_count_up(_fans, s.fans, "+")
	_news.text = _news_of(s)
	for old: Node in _missions.get_children():
		old.queue_free()
	for m: Career.Result in s.missions:
		var row: MissionRow = MISSION.instantiate()
		_missions.add_child(row)
		row.setup(m.id, m.count, m.done)


func _news_of(s: Career.Summary) -> String:
	var lines: PackedStringArray = ["Subes del puesto %d al %d del ranking." % [s.place_before, s.place_after] if s.place_before != s.place_after else "Sigues en el puesto %d del ranking." % s.place_after]
	if not s.new_license.is_empty():
		lines.append("Nueva licencia: %s. Tienes un traje nuevo en la base." % s.new_license)
	if s.opened_oath:
		lines.append("Desbloqueaste el Juramento de Héroe: elígelo en la base.")
	if s.record_cores > 0:
		lines.append("Récord de juramento: %d de peligro, +%d núcleos." % [s.oath, s.record_cores])
	if s.support > 0:
		lines.append("El Modo Apoyo sube al %d %%." % s.support)
	return " ".join(lines)


func _count_up(label: Label, total: int, prefix: String) -> void:
	label.text = prefix + "0"
	var tween: Tween = create_tween()
	tween.tween_interval(0.25)
	tween.tween_method(func(n: float) -> void: label.text = prefix + str(roundi(n)), 0.0, float(total), 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
