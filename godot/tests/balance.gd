extends SceneTree
## Equilibrio: juega partidas sin gráficos y resume el resultado.
## godot --headless --path . -s tests/balance.gd -- [partidas] [reacción 0-1] [estilo] [plan 0-4] [técnica] [rango]
## Con estilo y plan se pueden lanzar varios a la vez, uno por núcleo.

const FULL: Dictionary = {"vida": 5, "fuerza": 5, "reflejos": 1, "segunda": 2, "chispa": 2, "contactos": 3, "ahorros": 3}
const HALF: Dictionary = {"vida": 2, "fuerza": 2, "reflejos": 1, "segunda": 1}
const PLANS: Array[Array] = [
	["base nueva", {}, {}], ["base media", HALF, {}], ["base máxima", FULL, {}],
	["máxima, 6 peligro", FULL, {"dureza": 2, "golpes": 2, "prisa": 1}],
	["máxima, todo", FULL, {"dureza": 3, "golpes": 3, "prisa": 2, "horda": 2, "curas": 2, "reloj": 2, "precios": 2, "titan": 1}],
]


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var games: int = int(args[0]) if args.size() > 0 else 40
	var skill: float = float(args[1]) if args.size() > 1 else 0.7
	for style: StyleData in GameData.catalog.styles:
		if args.size() > 2 and style.id != StringName(args[2]):
			continue
		for i: int in PLANS.size():
			if args.size() > 3 and i != int(args[3]):
				continue
			var plan: Array = PLANS[i]
			_series(style.id, plan[0], plan[1], Oath.read(plan[2]), games, skill, StringName(args[4]) if args.size() > 4 else &"", int(args[5]) if args.size() > 5 else 1)
	quit()


func _series(style: StringName, label: String, levels: Dictionary, oath: Dictionary[StringName, int], games: int, skill: float, technique: StringName, rank: int) -> void:
	var won: int = 0
	var rooms: float = 0.0
	var time: float = 0.0
	var cores: float = 0.0
	for i: int in games:
		var run: Run = Run.create(style, levels, oath, [], GameData.catalog.allies[i % 4].id)
		run.equip(technique, rank)
		var bot := Bot.new(skill)
		var frames: int = 0
		while run.phase != &"won" and run.phase != &"lost":
			run.step(1.0 / 60.0, bot.drive(run))
			run.events.clear()
			frames += 1
			if frames > 60 * 1500:
				push_error("Partida atascada en la sala %d (%s)" % [run.room, run.stage])
				break
		won += 1 if run.phase == &"won" else 0
		rooms += run.room
		time += run.time
		cores += run.cores_won
		run.dispose()
	var line: String = "%-7s %-17s victorias %3d %%  sala media %4.1f  tiempo %5.0f s  núcleos %5.1f"
	if technique:
		label = "%s %d" % [technique, rank]
	print(line % [style, label, roundi(100.0 * won / games), rooms / games, time / games, cores / games])
