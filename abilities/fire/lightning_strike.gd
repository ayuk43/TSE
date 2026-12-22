extends ElementMove
## Lightning Strike (R, ultimate): charge for a second with lightning
## crackling around you, then call down a bolt on the nearest enemy in front
## (or the ground ahead). Huge damage and a short stun.


func _perform() -> void:
	var b: FireBalance = nums()
	fighter.face(fighter.aim_direction())
	fighter.start_action(b.lightning_charge_time + 0.3, &"cast", 0.0)
	var glow := OmniLight3D.new()
	glow.light_color = Vfx.LIGHTNING
	glow.omni_range = 5.0
	fighter.add_child(glow)
	glow.position = Vector3.UP * 1.3
	var held: float = 0.0
	while held < b.lightning_charge_time:
		glow.light_energy = randf_range(1.0, 5.0)
		var spark: Vector3 = fighter.global_position + Vector3(randf_range(-0.6, 0.6), randf_range(0.6, 1.9), randf_range(-0.6, 0.6))
		Vfx.beam(fighter, spark, spark + Vector3(randf_range(-0.5, 0.5), randf_range(-0.5, 0.5), randf_range(-0.5, 0.5)), 0.03, Vfx.LIGHTNING, 0.08)
		if not await wait(0.06):
			glow.queue_free()
			return
		held += 0.06
	glow.queue_free()
	var target: Node3D = Aim.target_in_cone(fighter, fighter.aim_direction(), b.lightning_range, 45.0)
	var ground: Vector3 = target.global_position if target else fighter.global_position + fighter.aim_direction() * 10.0
	ground.y = fighter.global_position.y if target == null else target.global_position.y
	Vfx.lightning(fighter, ground)
	Player.shake_near(fighter, ground, 0.3, 0.4, 30.0)
	var center: Vector3 = ground + Vector3.UP * 1.0
	for hit_target: Node3D in Melee.find_targets(fighter, center, b.lightning_radius, center + Vector3.UP * 3.0):
		var hit := Hit.new(scaled(b.lightning_damage), fighter, Melee.push_away(ground, hit_target, 3.0, 2.0))
		hit.is_finisher = true
		hit.effects.append(Stun.new(fighter, b.lightning_stun))
		Hit.deliver(hit_target, hit)
