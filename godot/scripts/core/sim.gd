class_name Sim
extends RefCounted
## Piezas pequeñas de una partida. Solo guardan datos.

## Lo que quien juega quiere hacer en este fotograma.
class Controls:
	var move := Vector2.ZERO
	var aim := Vector2.ZERO
	var has_aim: bool = false
	var fire: bool = false
	var special: bool = false
	var dash: bool = false
	var shock: bool = false
	var ult: bool = false
	var over: bool = false
	var ally: bool = false


## Aviso de las reglas para la escena: sonido, luz, partículas…
class Event:
	var kind: StringName
	var pos: Vector2
	var to: Vector2
	var r: float = 0.0
	var n: int = 0
	var src: StringName
	var who: Actor = null
	var dir: float = 0.0
	var half: float = 0.0
	var side: int = 1
	var step: int = 0
	var lift: float = 0.0
	var foe_side: bool = false    ## El efecto lo causa un rival.
	var color := Color.WHITE
	var text: String = ""
	var time: float = 0.0


class Cue:
	var t: float
	var run: Callable

	func _init(p_t: float, p_run: Callable) -> void:
		t = p_t
		run = p_run


class Shot:
	var kind: StringName
	var pos: Vector2
	var vel: Vector2
	var r: float
	var damage: float
	var hits: int = 1
	var pierce: bool = false
	var touched: Dictionary[Foe, bool] = {}
	var from: Vector2
	var life: float = INF
	var bounces: int = 0          ## Rebotes que le quedan.
	var bounce_power: float = 0.0
	var far_power: float = 0.0    ## Daño extra a distancia máxima.
	var blast: float = 0.0        ## Daño en área al acertar.
	var homing: bool = false


## Zona marcada en el suelo antes de un golpe.
class Tell:
	var kind: StringName
	var owner: Foe
	var pos: Vector2
	var to: Vector2
	var r: float
	var duration: float
	var progress: float = 0.0
	var resolve: Callable


class Fire:
	var pos: Vector2
	var r: float = 22.0
	var t: float = 2.4
	var dps: float = 0.0
	var tick: float = 0.0


class Halo:
	var pos: Vector2
	var r: float = 84.0
	var t: float = 5.2
	var tick: float = 0.0
	var healed: int = 0


class Prop:
	var kind: StringName
	var pos: Vector2
	var r: float
	var fuse: float = 0.0

	func _init(p_kind: StringName, p_pos: Vector2, p_r: float) -> void:
		kind = p_kind
		pos = p_pos
		r = p_r


class Civil:
	var pos: Vector2
	var look: int = 0
	var state: StringName = &"trapped"
	var progress: float = 0.0
	var helped: bool = false
	var t: float = 0.0
	var facing: int = 1
	var running: bool = false


class Reward:
	var type: StringName
	var mentor: StringName

	func _init(p_type: StringName, p_mentor: StringName = &"") -> void:
		type = p_type
		mentor = p_mentor


class Door:
	var type: StringName
	var reward: Reward
	var hard: bool = false
	var rescue: bool = false
	var pos: Vector2
	var age: float = 0.0

	func _init(p_type: StringName, p_reward: Reward, p_hard: bool = false) -> void:
		type = p_type
		reward = p_reward
		hard = p_hard


class Pickup:
	var pos: Vector2
	var reward: Reward
	var kiosk: bool = false


## Trato con Trueque: pagas `price` durante `left` salas de combate y después ganas `gift`.
class Deal:
	var price: ClauseData
	var gift: ClauseData
	var tier: int = 0
	var left: int = 0

	func _init(p_price: ClauseData, p_gift: ClauseData, p_tier: int, p_left: int) -> void:
		price = p_price
		gift = p_gift
		tier = p_tier
		left = p_left


## Una carta de una oferta. Según el tipo usa `boon`, `module`, `deal` o los datos de la tienda.
class Choice:
	var boon: BoonData = null
	var module: ModuleData = null
	var deal: Deal = null
	var tier: int = 0
	var from_tier: int = -1
	var id: StringName
	var title: String = ""
	var icon: StringName
	var cost: int = 0
	var text: String = ""
	var sold: bool = false


class Offer:
	var kind: StringName
	var mentor: StringName
	var line: String = ""
	var choices: Array[Choice] = []

	func _init(p_kind: StringName) -> void:
		kind = p_kind


class Spec:
	var kind: StringName
	var elite: bool = false
	var boss: bool = false
	var summoned: bool = false

	func _init(p_kind: StringName, p_elite: bool = false, p_boss: bool = false, p_summoned: bool = false) -> void:
		kind = p_kind
		elite = p_elite
		boss = p_boss
		summoned = p_summoned


class Stats:
	var rescued: int = 0
	var dodges: int = 0
	var slams: int = 0
	var clean: int = 0
	var top_rank: int = 0
	var control: int = 0
	var barrels: int = 0
	var elites: int = 0
	var duel: int = 0
	var kills: int = 0
	var win: int = 0
	var guards: int = 0
	var calls: int = 0

	const KEYS: Array[StringName] = [&"rescued", &"dodges", &"slams", &"clean", &"top_rank", &"control", &"barrels", &"elites", &"duel", &"kills", &"win", &"guards", &"calls"]

	func to_dict() -> Dictionary:
		var out: Dictionary = {}
		for key: StringName in KEYS:
			out[String(key)] = get(key)
		return out

	func from_dict(data: Dictionary) -> void:
		for key: StringName in KEYS:
			set(key, int(data.get(String(key), 0)))
