class_name ShadowLayer
extends Node2D
## Sombras de los personajes y el anillo del héroe.

var run: Run = null
var views: Dictionary[Actor, ActorView] = {}
var clock: float = 0.0
var glints: bool = false   ## Destello en los charcos, cuando no hay reflejos de verdad.


func _draw() -> void:
	if not run:
		return
	for a: Actor in views:
		var v: ActorView = views[a]
		if glints:
			var shine: Color = v.tone() if a is Hero else Palette.RED
			for i: int in 3:
				Pix.box(self, Color(shine, 0.16 - i * 0.04), a.pos.x - 5.0 + i * 2.0 + roundf(sin(clock * 5.0 + i)), a.pos.y + 3.0 + i * 6.0, 10.0 - i * 3.0, 5)
		var r: float = 34.0 if a.kind == &"boss" else 21.0 if a.kind == &"brute" else 11.0 if a.kind == &"bomb" else 14.0
		Pix.oval(self, a.pos, r / (1.0 + v.height / 70.0) * v.width, Palette.SHADE, 0.38)
	var h: Hero = run.hero
	if not views.has(h):
		return
	var tone: Color = views[h].tone()
	Pix.dashes(self, h.pos, 16, Color.WHITE if h.invuln > 0.0 and run.stage != &"finale" else tone, 8, clock * 0.6, 1.0, 0.6)
	if h.charge >= 100.0:
		Pix.dashes(self, h.pos, 21.0 + sin(clock * 6.0) * 2.0, Palette.GOLD, 5, -clock, 2.0, 0.5)
