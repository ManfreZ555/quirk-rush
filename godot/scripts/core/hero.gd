class_name Hero
extends Actor
## El personaje que controla quien juega.

var invuln: float = 0.0
var since_dash: float = 9.0
var dashes: int = 1
var max_dashes: int = 1
var charge: float = 0.0
var lives: int = 0
var limit: float = 60.0      ## Energía del Límite, de 0 a 100.
var over: bool = false       ## Límite activado.
var strain: float = 0.0      ## Agotamiento tras pasarse del Límite.
var counter: float = 0.0     ## Tiempo para aprovechar el contraataque.
var dodged: bool = false
var push: float = 0.0
var push_dir: float = 0.0
var cd_special: float = 0.0
var cd_shock: float = 0.0
var cd_dash: float = 0.0
var max_special: float = 3.0
var max_shock: float = 5.0
var max_dash: float = 0.85


func _init() -> void:
	kind = &"hero"
