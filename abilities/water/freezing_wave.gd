extends ElementMove
## Freezing Wave (L): a wave of water rolls forward along the ground. Anyone
## it reaches is frozen in a block of ice.


func _cooldown_seconds() -> float:
	return (nums() as WaterBalance).wave_cooldown


func _perform() -> void:
	var b: WaterBalance = nums()
	var aim: Vector3 = fighter.aim_direction()
	fighter.face(aim)
	fighter.start_action(0.4, &"slam", 0.2)
	if not await wait(0.15):
		return
	var wave := Sweeper.create(fighter, fighter.global_position + aim * 1.0, aim, b.wave_speed, b.wave_range / b.wave_speed, b.wave_width * 0.5)
	# Looks: a curling wall of water with spray and ice left behind.
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(b.wave_width, 1.2, 0.7)
	body.mesh = box
	body.material_override = VfxLook.water_material(0.7)
	body.position = Vector3.UP * 0.6
	wave.add_child(body)
	var crest := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.3
	cap.height = b.wave_width
	crest.mesh = cap
	crest.rotation.z = PI / 2.0
	crest.position = Vector3(0.0, 1.25, 0.2)
	crest.material_override = VfxLook.water_material(0.85, Vfx.WATER_LIGHT)
	wave.add_child(crest)
	var spray := Vfx.trail(wave, Vfx.WATER_LIGHT, 0.1, 50, 0.5, 5.0)
	spray.position = Vector3.UP * 1.2
	spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	spray.emission_box_extents = Vector3(b.wave_width * 0.5, 0.2, 0.2)
	wave.on_touch = func(target: Node3D) -> void:
		var hit := Hit.new(scaled(b.wave_damage), fighter, aim * 1.5)
		hit.effects.append(Freeze.new(fighter, b.wave_freeze_time))
		Hit.deliver(target, hit)
		Vfx.particles(target, target.global_position + Vector3.UP, Vfx.ICE, 20, 3.0, 0.5, 3.0, 0.08)
	# Ice spikes left along the path.
	while is_instance_valid(wave):
		Vfx.ice_spike(fighter, wave.global_position + wave.global_basis.x * randf_range(-1.0, 1.0), 0.6, 0.8)
		await get_tree().create_timer(0.12, false, true).timeout
