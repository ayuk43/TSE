extends ElementMove
## Air Sphere (R, ultimate): gathers the air, then releases a giant sphere of
## wind that blasts everyone far away.


func _perform() -> void:
	var b: AirBalance = nums()
	fighter.start_action(0.6, &"cast", 0.0)
	for i in 3:  # Gathering: rings pull inward.
		Vfx.swirl(fighter, fighter.global_position + Vector3.UP * (0.5 + i * 0.6), 2.5 - i * 0.5, Vfx.AIR, 0.25, 0.2)
	if not await wait(0.3):
		return
	var center: Vector3 = fighter.global_position + Vector3.UP * 1.0
	for target: Node3D in Melee.find_targets(fighter, center, b.sphere_radius, center):
		var hit := Hit.new(scaled(b.sphere_damage), fighter, Melee.push_away(fighter.global_position, target, b.sphere_push, b.sphere_lift))
		hit.is_finisher = true
		Hit.deliver(target, hit)
	Vfx.burst(fighter, center, b.sphere_radius, Color(0.9, 0.93, 1.0), 0.6)
	Vfx.wind_trails(fighter, 10, b.sphere_radius * 0.5, Vfx.AIR, 0.8, Vector3.UP, 3.0)
	for i in 4:
		Vfx.swirl(fighter, center + Vector3.UP * (i - 1.5) * 0.8, b.sphere_radius * (0.6 + i * 0.12), Vfx.AIR, 0.6, 0.3)
	Vfx.particles(fighter, center, Vfx.AIR, 80, b.sphere_radius * 2.0, 0.7, 0.0, 0.12, Vector3.UP, 180.0)
	Vfx.flash(fighter, center, Color(0.9, 0.95, 1.0), 6.0, b.sphere_radius * 2.0, 0.4)
	Player.shake_near(fighter, center, 0.3, 0.5, b.sphere_radius * 2.5)
