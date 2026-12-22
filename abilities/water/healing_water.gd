extends ElementMove
## Healing Water (V): glowing water swirls around you and soaks into your
## wounds, healing you a bit at a time. You can still move and fight.

const TICK: float = 0.25

var _globes: Node3D = null


func _cooldown_seconds() -> float:
	return (nums() as WaterBalance).heal_cooldown


func _perform() -> void:
	var b: WaterBalance = nums()
	fighter.start_action(0.3, &"cast", 0.3)
	_globes = _make_globes()
	Vfx.sheet(fighter, fighter.global_position + Vector3.UP * 1.0, Vfx.FLIPBOOKS + "splash_white.png", Vector2i(4, 4), 2.2, 0.45, Color(0.6, 1.0, 0.9))
	var per_tick: float = b.heal_amount * TICK / b.heal_time
	var time: float = 0.0
	while time < b.heal_time:
		if not await wait(TICK):
			break
		time += TICK
		fighter.heal(per_tick)
		Vfx.particles(fighter, fighter.global_position + Vector3.UP * 0.3, Color(0.55, 1.0, 0.85), 6, 1.6, 0.8, 1.0, 0.1, Vector3.UP, 40.0)
	if is_instance_valid(_globes):
		var fade := _globes.create_tween()
		fade.tween_property(_globes, "scale", Vector3.ONE * 0.05, 0.3).set_ease(Tween.EASE_IN)
		fade.tween_callback(_globes.queue_free)
	_globes = null


## Three balls of glowing water circling the fighter at different heights.
func _make_globes() -> Node3D:
	var root := Node3D.new()
	fighter.add_child(root)
	var material := VfxLook.water_material(0.6, Color(0.35, 0.95, 0.85), 0.3)
	for i in 3:
		var arm := Node3D.new()
		root.add_child(arm)
		arm.rotation.y = TAU * i / 3.0
		var globe := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.22
		sphere.height = 0.44
		globe.mesh = sphere
		globe.material_override = material
		globe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arm.add_child(globe)
		globe.position = Vector3(0.0, 0.5 + i * 0.5, 0.95)
		var trail := Vfx.trail(globe, Color(0.55, 1.0, 0.85), 0.1, 24, 0.35)
		trail.position = Vector3.ZERO
		var bob := globe.create_tween().set_loops()
		bob.tween_property(globe, "position:y", globe.position.y + 0.35, 0.6).set_trans(Tween.TRANS_SINE)
		bob.tween_property(globe, "position:y", globe.position.y, 0.6).set_trans(Tween.TRANS_SINE)
	var light := OmniLight3D.new()
	light.light_color = Color(0.5, 1.0, 0.85)
	light.light_energy = 1.5
	light.omni_range = 3.0
	root.add_child(light)
	light.position = Vector3.UP
	root.create_tween().set_loops().tween_property(root, "rotation:y", TAU, 1.1).as_relative()
	return root
