extends SceneTree
## Partidas completas en el juego de verdad: menús, cartas, planos, guardado y final.
##   godot --path godot --headless --fixed-fps 60 -s tests/play.gd -- [estilo] [partidas] [semilla] [técnica]

const SECONDS_LIMIT: float = 700.0
const VIEW_NAMES: PackedStringArray = ["HOME", "BASE", "HELP", "OPTIONS", "PLAYING", "OFFER", "PAUSE", "END"]

var style: StringName = &"punos"
var games: int = 1
var game: Node = null            ## Sin tipo: los autoloads aún no existen al compilar este archivo.
var hands: Node = null
var seen: Dictionary[String, int] = {}
var wait: int = 0
var clock: float = 0.0
var done: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		style = StringName(args[0])
	if args.size() > 1:
		games = int(args[1])
	seed(int(args[2]) if args.size() > 2 else 1)
	_begin.call_deferred()


func _begin() -> void:
	var save: Node = root.get_node(^"Save")
	save.folder = "user://pruebas"   # nunca la partida de verdad
	DirAccess.make_dir_recursive_absolute(save.folder)
	save.data = Progress.new()
	var progress: Progress = save.data
	progress.style = style
	progress.prisma_unlocked = true
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 3:
		progress.techniques[args[3]] = 3
		progress.technique_of[String(style)] = args[3]
	game = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	hands = (load("res://tests/bot_input.gd") as GDScript).new()
	game.add_child(hands)
	game._hands = hands
	process_frame.connect(_frame)
	game._on_chosen(&"play")


func _frame() -> void:
	clock += 1.0 / 60.0
	hands.run = game._run
	var view: String = VIEW_NAMES[game._view]
	seen[view] = seen.get(view, 0) + 1
	wait = maxi(0, wait - 1)
	if clock > SECONDS_LIMIT * games:
		push_error("La partida no termina: vista %s" % view)
		quit(1)
	elif wait == 0 and view == "OFFER":
		_choose()
	elif wait == 0 and view == "END":
		_close_game()


## Pulsa una carta de verdad; si la tienda no deja comprar, sale.
func _choose() -> void:
	wait = 20
	var offer: Object = game._run.offer
	if offer.kind == &"shop":
		var left: Array = offer.choices.filter(func(c: Object) -> bool: return not c.sold and c.cost <= game._run.credits)
		if left.is_empty():
			game._offer.get_node(^"%Leave").pressed.emit()
			return
		game._offer._cards[offer.choices.find(left[0])].pressed.emit()
		return
	game._offer._cards[randi() % offer.choices.size()].pressed.emit()


func _close_game() -> void:
	done += 1
	print("Partida %d (%s): %s en la sala %s, %s" % [done, style, game._end._verdict.text, game._end._room.text, game._end._time.text])
	if done >= games:
		print("Fotogramas por vista: ", seen)
		process_frame.disconnect(_frame)
		game.queue_free()
		await process_frame
		quit()
		return
	wait = 30
	hands.run = null
	game._on_chosen(&"play")
