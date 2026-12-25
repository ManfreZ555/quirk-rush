class_name FoeData
extends Resource
## Números base de un rival. Suben con la sala y con el nivel de amenaza.

@export var id: StringName
@export var hp: int
@export var radius: float
@export var speed: float
## Lo que «gasta» al preparar una oleada.
@export var cost: float
@export var coins: int
## Altura del dibujo, para colocar la barra de vida.
@export var height: float = 48.0
