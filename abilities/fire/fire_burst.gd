extends ElementMove
## Fire Burst (Q): an explosion of fire all around that throws enemies back.


func _cooldown_seconds() -> float:
	return (nums() as FireBalance).burst_cooldown


func _perform() -> void:
	var b: FireBalance = nums()
	fighter.start_action(0.35, &"guard", 0.0)
	var center: Vector3 = fighter.global_position + Vector3.UP * 1.0
	for target: Node3D in Melee.find_targets(fighter, center, b.burst_radius, center):
		var hit := Hit.new(scaled(b.burst_damage), fighter, Melee.push_away(fighter.global_position, target, b.burst_knockback, 3.0))
		Hit.deliver(target, hit)
	Vfx.burst(fighter, center, b.burst_radius, Vfx.FIRE, 0.4)
	Vfx.ground_circle(fighter, fighter.global_position, b.burst_radius, Vfx.FIRE, 0.6)
	Vfx.particles(fighter, center, Vfx.FIRE_LIGHT, 60, b.burst_radius * 3.0, 0.5, -1.0, 0.12, Vector3.UP, 180.0)
	Vfx.flash(fighter, center, Vfx.FIRE, 10.0, b.burst_radius * 4.0, 0.3)
	FrozenFloor.melt_in_sphere(fighter, fighter.global_position, b.burst_radius)
	Player.shake_near(fighter, center, 0.12, 0.25)
