class_name Mirror
extends CanvasGroup
## Los personajes, reflejados en el suelo mojado o pulido. Van todos en un solo
## grupo: el reflejo cuesta lo mismo con uno que con diez.

const SQUASH: float = 0.7   ## El suelo está inclinado: el reflejo sale más corto.

var _rigs: Array[Rig] = []


func sync(views: Dictionary[Actor, ActorView], scenery: Scenery, clock: float) -> void:
	visible = scenery.mirror > 0.0
	if not visible:
		return
	self_modulate.a = scenery.mirror
	var ink: ShaderMaterial = material as ShaderMaterial
	ink.set_shader_parameter(&"clock", clock)
	ink.set_shader_parameter(&"sway", scenery.mirror_sway)
	ink.set_shader_parameter(&"floor_color", scenery.floor_color)
	var used: int = 0
	for a: Actor in views:
		if used == _rigs.size():
			var rig := Rig.new()
			add_child(rig)
			_rigs.append(rig)
		var to: Rig = _rigs[used]
		used += 1
		views[a].copy_rig(to)
		to.transform = Transform2D(Vector2.RIGHT, Vector2(0.0, -SQUASH), views[a].position) * to.transform
		to.visible = views[a].visible
	for i: int in range(used, _rigs.size()):
		_rigs[i].visible = false
