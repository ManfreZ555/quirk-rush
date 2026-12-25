class_name Catalog
extends Resource
## Todo lo que se puede equilibrar del juego. Ábrelo en el Inspector:
## res://resources/catalog.tres

const RARITY_NAMES: PackedStringArray = ["Común", "Raro", "Épico", "Legendario"]
const RARITY_COLORS: Array[Color] = [Color("c4cdf0"), Color("4fb8ff"), Color("cf86ff"), Color("ffb03a")]
const RARITY_POWER: PackedFloat64Array = [1.0, 1.4, 1.85, 2.4]
const DUO_NAME: String = "Sinergia"
const DUO_COLOR := Color("ff7ac8")
const SLOT_NAMES: Dictionary[String, String] = {"attack": "Ataque", "special": "Especial", "dash": "Esquive", "shock": "Pulso", "passive": "Pasiva", "duo": "Sinergia"}

@export var mentors: Array[MentorData] = []
@export var boons: Array[BoonData] = []
@export var duos: Array[BoonData] = []
@export var modules: Array[ModuleData] = []
@export var styles: Array[StyleData] = []
@export var heroes: Array[HeroData] = []
@export var allies: Array[AllyData] = []
@export var foes: Array[FoeData] = []
@export var upgrades: Array[UpgradeData] = []
@export var missions: Array[MissionData] = []
@export var costumes: Array[CostumeData] = []

var _index: Dictionary[StringName, Dictionary] = {}


func mentor(id: StringName) -> MentorData:
	return _find(&"mentor", mentors, id)


func boon(id: StringName) -> BoonData:
	var found: BoonData = _find(&"boon", boons, id)
	return found if found else _find(&"duo", duos, id) as BoonData


func module(id: StringName) -> ModuleData:
	return _find(&"module", modules, id)


func style(id: StringName) -> StyleData:
	return _find(&"style", styles, id)


func hero(id: StringName) -> HeroData:
	return _find(&"hero", heroes, id)


func ally(id: StringName) -> AllyData:
	return _find(&"ally", allies, id)


func foe(id: StringName) -> FoeData:
	return _find(&"foe", foes, id)


func upgrade(id: StringName) -> UpgradeData:
	return _find(&"upgrade", upgrades, id)


func mission(id: StringName) -> MissionData:
	return _find(&"mission", missions, id)


func costume(id: StringName) -> CostumeData:
	return _find(&"costume", costumes, id)


## Color de un don: el de su mentor, o el de las sinergias.
func boon_color(b: BoonData) -> Color:
	return DUO_COLOR if b.is_duo() else mentor(b.mentors[0]).color


func boon_icon(b: BoonData) -> StringName:
	return &"core" if b.is_duo() else mentor(b.mentors[0]).icon


func _find(group: StringName, list: Array, id: StringName) -> Resource:
	if not _index.has(group):
		var map: Dictionary[StringName, Resource] = {}
		for item: Resource in list:
			map[item.get(&"id")] = item
		_index[group] = map
	return _index[group].get(id)
