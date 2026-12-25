class_name Progress
extends RefCounted
## Lo que se conserva entre partidas. Se guarda como JSON legible.

const VERSION: int = 1

class Options:
	var music: float = 1.0
	var effects: float = 1.0
	var shake: float = 1.0
	var flashes: bool = true
	var cutins: bool = true
	var rumble: bool = true
	var muted: bool = false
	var fullscreen: bool = false

	const KEYS: Array[StringName] = [&"music", &"effects", &"shake", &"flashes", &"cutins", &"rumble", &"muted", &"fullscreen"]


class Mission:
	var id: StringName
	var count: int = 0

	func _init(p_id: StringName, p_count: int = 0) -> void:
		id = p_id
		count = p_count


var cores: int = 0
var levels: Dictionary[String, int] = {}
var style: StringName = &"punos"
var threat: int = 0
var max_threat: int = 0
var met: PackedStringArray = []
var runs: int = 0
var wins: int = 0
var best: int = 0
var fans: int = 0
var costume: StringName = &"cenit"
var ally: StringName = &"cometa"
var prisma_unlocked: bool = false
var missions: Array[Mission] = []
var recent_missions: PackedStringArray = []
var missions_done: int = 0
var tips_seen: PackedStringArray = []
var run: Dictionary = {}          ## Partida a medias; vacío si no hay.
var options := Options.new()


func level_of(upgrade: StringName) -> int:
	return levels.get(String(upgrade), 0)


func to_dict() -> Dictionary:
	var opts: Dictionary = {}
	for key: StringName in Options.KEYS:
		opts[String(key)] = options.get(key)
	return {
		"version": VERSION, "cores": cores, "levels": levels, "style": String(style), "threat": threat, "max_threat": max_threat, "met": met,
		"runs": runs, "wins": wins, "best": best, "fans": fans, "costume": String(costume), "ally": String(ally), "prisma": prisma_unlocked,
		"missions": missions.map(func(m: Mission) -> Array: return [String(m.id), m.count]), "recent_missions": recent_missions, "missions_done": missions_done,
		"tips_seen": tips_seen, "run": run, "options": opts,
	}


## Lee un archivo guardado; lo que falte o no cuadre se queda en su valor inicial.
static func from_dict(d: Dictionary) -> Progress:
	var p := Progress.new()
	var catalog: Catalog = GameData.catalog
	for key: String in ["cores", "threat", "max_threat", "runs", "wins", "best", "fans", "missions_done"]:
		if d.get(key) is float or d.get(key) is int:
			p.set(key, maxi(0, int(d[key])))
	for key: String in ["met", "recent_missions", "tips_seen"]:
		if d.get(key) is Array:
			p.set(key, PackedStringArray(d[key] as Array))
	p.prisma_unlocked = d.get("prisma") == true
	p.max_threat = mini(p.max_threat, GameData.MAX_THREAT)
	p.threat = mini(p.threat, p.max_threat)
	if d.get("levels") is Dictionary:
		for u: UpgradeData in catalog.upgrades:
			p.levels[String(u.id)] = clampi(int((d["levels"] as Dictionary).get(String(u.id), 0)), 0, u.costs.size())
	p._read_choices(d)
	if d.get("missions") is Array:
		for m: Variant in d["missions"]:
			if m is Array and (m as Array).size() == 2 and catalog.mission(StringName(str(m[0]))):
				p.missions.append(Mission.new(StringName(str(m[0])), int(m[1])))
	if d.get("run") is Dictionary:
		p.run = d["run"]
	if d.get("options") is Dictionary:
		p._read_options(d["options"] as Dictionary)
	return p


func _read_choices(d: Dictionary) -> void:
	var wanted := StringName(str(d.get("style", "punos")))
	if GameData.catalog.style(wanted) and (wanted != &"prisma" or prisma_unlocked):
		style = wanted
	var suit: CostumeData = GameData.catalog.costume(StringName(str(d.get("costume", "cenit"))))
	if suit and fans >= suit.fans:
		costume = suit.id
	var friend: AllyData = GameData.catalog.ally(StringName(str(d.get("ally", "cometa"))))
	if friend and fans >= friend.fans:
		ally = friend.id


func _read_options(d: Dictionary) -> void:
	for key: StringName in Options.KEYS:
		var value: Variant = d.get(String(key))
		if options.get(key) is bool:
			if value is bool:
				options.set(key, value)
		elif value is float or value is int:
			options.set(key, clampf(float(value), 0.0, 1.0))
