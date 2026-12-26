class_name GameData
extends RefCounted
## Acceso al catálogo y a las tablas fijas de la partida.

static var catalog: Catalog = load("res://resources/catalog.tres")

const CALL_TIME: float = 30.0       ## Segundos de combate entre llamada y llamada a tu aliado.
const GUARD: float = 70.0           ## Aguante del escudo de los escuderos.

const LICENSE_FANS: PackedInt32Array = [0, 90, 240, 480, 850, 1400]
const LICENSE_NAMES: PackedStringArray = ["Estudiante", "Licencia provisional", "Ayudante", "Profesional", "Élite", "Leyenda"]

const FLAIR_AT: PackedFloat64Array = [0.0, 18.0, 40.0, 64.0, 87.0]
const FLAIR_NAMES: PackedStringArray = ["D", "C", "B", "A", "S"]
const FLAIR_WORDS: PackedStringArray = ["", "¡BIEN!", "¡GENIAL!", "¡HEROICO!", "¡LEYENDA!"]
const FLAIR_COLORS: Array[Color] = [Color("b3b0d9"), Color("8fdcff"), Color("7dffb0"), Color("ffb03a"), Color("ff5fd2")]

const ROUTE: Array[StringName] = [&"fight", &"fight", &"fight", &"elite", &"shop", &"fight", &"duel", &"fight", &"fight", &"shop", &"boss"]
const ZONE_NAMES: PackedStringArray = ["Academia Cénit", "Distrito Neón", "Cima del Titán", "Festival de Héroes"]

const REWARD_NAMES: Dictionary[StringName, String] = {&"module": "Taller", &"heart": "Vitalidad", &"training": "Entreno", &"credits": "Créditos", &"cores": "Núcleos", &"shop": "Tienda", &"boss": "Titán", &"duel": "Festival", &"deal": "Trueque"}
const REWARD_ICONS: Dictionary[StringName, StringName] = {&"module": &"gear", &"heart": &"heart", &"training": &"up", &"credits": &"coin", &"cores": &"core", &"shop": &"shop", &"boss": &"skull", &"duel": &"cup", &"deal": &"swap"}
const REWARD_COLORS: Dictionary[StringName, Color] = {&"module": Color("ff9f6b"), &"heart": Color("ff5f80"), &"training": Color("7dffb0"), &"credits": Color("ffd34c"), &"cores": Color("a99bff"), &"shop": Color("6fe3ff"), &"boss": Color("ff3c60"), &"duel": Color("ffd034"), &"deal": Color("c6ff5a")}


static func license_of(fans: int) -> String:
	return LICENSE_NAMES[license_level(fans)]


static func license_level(fans: int) -> int:
	var level: int = 0
	for i: int in LICENSE_FANS.size():
		if fans >= LICENSE_FANS[i]:
			level = i
	return level


## Puesto en el ranking de héroes: baja deprisa al principio y luego cuesta más.
static func position_of(fans: int) -> int:
	return maxi(1, roundi(300.0 * exp(-fans / 300.0)))


static func reward_name(reward: Sim.Reward) -> String:
	return catalog.mentor(reward.mentor).title if reward.type == &"boon" else REWARD_NAMES[reward.type]


static func reward_icon(reward: Sim.Reward) -> StringName:
	return catalog.mentor(reward.mentor).icon if reward.type == &"boon" else REWARD_ICONS[reward.type]


static func reward_color(reward: Sim.Reward) -> Color:
	return catalog.mentor(reward.mentor).color if reward.type == &"boon" else REWARD_COLORS[reward.type]
