class_name Foe
extends Actor
## Un rival: robot, villano, compañero en el duelo o el Titán.

var armor: int = 0
var max_armor: int = 0
var speed: float = 0.0
var wait: float = 0.0
var pattern: int = 0
var rush: float = 0.0
var rush_damage: int = 18
var direction: float = 0.0
var knockback: float = 0.0
var burn_dps: float = 0.0
var burn_tick: float = 0.0
var slam: float = 0.0
var summoned: bool = false
var guard: float = 0.0
var open: float = 0.0
var look: float = 0.0
var evade: float = 1.0
var slip: float = 0.0
var zone_tick: float = 0.0
var steam: float = 0.0        ## Descanso entre dos choques térmicos.
