class_name BotInput
extends PlayerInput
## Mandos en manos del bot, para jugar la escena real sin nadie delante.

var bot := Bot.new()
var run: Run = null


func read(_hero_pos: Vector2) -> Sim.Controls:
	if not run:
		return Sim.Controls.new()
	var controls: Sim.Controls = bot.drive(run)
	if run.stage == &"enter":   # la partida espera el primer movimiento
		controls.move = Vector2.RIGHT
	return controls
