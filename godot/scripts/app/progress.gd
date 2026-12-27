class_name Progress
extends RefCounted
## Lo que se conserva entre partidas. Se guarda como JSON legible.

const VERSION: int = 1
const SUPPORT_START: float = 0.2   ## Modo Apoyo: resistencia inicial, por derrota y máxima.
const SUPPORT_STEP: float = 0.02
const SUPPORT_MAX: float = 0.8

class Options:
	var music: float = 1.0
	var effects: float = 1.0
	var shake: float = 1.0
	var flashes: bool = true
	var cutins: bool = true
	var rumble: bool = true
	var muted: bool = false
	var fullscreen: bool = false
	var support: bool = false        ## Modo Apoyo.
	var rich: bool = true            ## Resplandor, reflejos y ondas de choque.

	const KEYS: Array[StringName] = [&"music", &"effects", &"shake", &"flashes", &"cutins", &"rumble", &"muted", &"fullscreen", &"support", &"rich"]


class Mission:
	var id: StringName
	var count: int = 0

	func _init(p_id: StringName, p_count: int = 0) -> void:
		id = p_id
		count = p_count


var cores: int = 0
var levels: Dictionary[String, int] = {}
var style: StringName = &"punos"
var oath: Dictionary[StringName, int] = {}   ## Juramento de Héroe: condición → rango.
var oath_record: int = 0          ## Más puntos de juramento con los que has ganado.
var charm: StringName = &""       ## Amuleto; vacío si no llevas.
var techniques: Dictionary[String, int] = {}       ## Técnicas conseguidas: id → rango.
var technique_of: Dictionary[String, String] = {}  ## Técnica elegida en cada estilo; sin entrada, la de siempre.
var support_falls: int = 0        ## Derrotas con el Modo Apoyo activado.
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


func technique_rank(id: StringName) -> int:
	return techniques.get(String(id), 0)


## Técnica elegida para un estilo; vacío si pelea como siempre.
func technique_for(p_style: StringName) -> StringName:
	return StringName(technique_of.get(String(p_style), ""))


## Parte del daño que perdona el Modo Apoyo, esté o no activado.
func support_power() -> float:
	return minf(SUPPORT_MAX, SUPPORT_START + SUPPORT_STEP * support_falls)


func to_dict() -> Dictionary:
	var opts: Dictionary = {}
	for key: StringName in Options.KEYS:
		opts[String(key)] = options.get(key)
	return {
		"version": VERSION, "cores": cores, "levels": levels, "style": String(style), "oath": Oath.write(oath), "oath_record": oath_record, "charm": String(charm), "techniques": techniques, "technique_of": technique_of, "support_falls": support_falls, "met": met,
		"runs": runs, "wins": wins, "best": best, "fans": fans, "costume": String(costume), "ally": String(ally), "prisma": prisma_unlocked,
		"missions": missions.map(func(m: Mission) -> Array: return [String(m.id), m.count]), "recent_missions": recent_missions, "missions_done": missions_done,
		"tips_seen": tips_seen, "run": run, "options": opts,
	}


## Lee un archivo guardado; lo que falte o no cuadre se queda en su valor inicial.
static func from_dict(d: Dictionary) -> Progress:
	var p := Progress.new()
	var catalog: Catalog = GameData.catalog
	for key: String in ["cores", "oath_record", "support_falls", "runs", "wins", "best", "fans", "missions_done"]:
		if d.get(key) is float or d.get(key) is int:
			p.set(key, maxi(0, int(d[key])))
	for key: String in ["met", "recent_missions", "tips_seen"]:
		if d.get(key) is Array:
			p.set(key, PackedStringArray(d[key] as Array))
	p.prisma_unlocked = d.get("prisma") == true
	p._read_oath(d)
	if d.get("levels") is Dictionary:
		for u: UpgradeData in catalog.upgrades:
			p.levels[String(u.id)] = clampi(int((d["levels"] as Dictionary).get(String(u.id), 0)), 0, u.costs.size())
	p._read_techniques(d)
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


## Las partidas de la v0.6.0 traen un nivel de amenaza: se convierte en juramento.
func _read_oath(d: Dictionary) -> void:
	if d.has("oath"):
		oath = Oath.read(d["oath"])
	elif d.get("threat") is float or d.get("threat") is int:
		var reached: int = clampi(int(d["max_threat"]), 0, 5) if d.get("max_threat") is float or d.get("max_threat") is int else 0
		oath = Oath.from_threat(clampi(int(d["threat"]), 0, reached))
		oath_record = Oath.points(Oath.from_threat(reached - 1))
	oath_record = mini(oath_record, Oath.max_points())
	if wins == 0:   # se desbloquea al vencer al Titán
		oath = {}


func _read_techniques(d: Dictionary) -> void:
	var ranks: Dictionary = d["techniques"] if d.get("techniques") is Dictionary else {}
	var chosen: Dictionary = d["technique_of"] if d.get("technique_of") is Dictionary else {}
	for t: TechniqueData in GameData.catalog.techniques:
		var rank: Variant = ranks.get(String(t.id))
		if (rank is float or rank is int) and int(rank) > 0:
			techniques[String(t.id)] = mini(int(rank), t.max_rank())
			if str(chosen.get(String(t.style), "")) == String(t.id):
				technique_of[String(t.style)] = String(t.id)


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
	var gift: CharmData = GameData.catalog.charm(StringName(str(d.get("charm", ""))))
	if gift and Career.is_charm_open(self, gift):
		charm = gift.id


func _read_options(d: Dictionary) -> void:
	for key: StringName in Options.KEYS:
		var value: Variant = d.get(String(key))
		if options.get(key) is bool:
			if value is bool:
				options.set(key, value)
		elif value is float or value is int:
			options.set(key, clampf(float(value), 0.0, 1.0))
