extends ElementMove
## Air Vortex (Q): a whirlwind spins around you and sends enemy projectiles
## straight back at whoever threw them.

var _active_until: float = -1.0


func _cooldown_seconds() -> float:
	return (nums() as AirBalance).vortex_cooldown


func _perform() -> void:
	var b: AirBalance = nums()
	fighter.start_action(0.3, &"spin", 0.7)
	var sphere := SphereShape3D.new()
	sphere.radius = b.vortex_radius
	var zone := DamageZone.create(fighter, sphere, Vector3.UP * 1.0, fighter, fighter)
	zone.deflects_projectiles = true
	zone.lifetime = b.vortex_time
	_active_until = _now() + b.vortex_time
	# Nudge close enemies away as it starts.
	var center: Vector3 = fighter.global_position + Vector3.UP
	for target: Node3D in Melee.find_targets(fighter, center, b.vortex_radius, center):
		Hit.deliver(target, Hit.new(0.0, fighter, Melee.push_away(fighter.global_position, target, 6.0, 1.0)))
	var wind := Vfx.trail(fighter, Vfx.AIR, 0.08, 50, 0.4)
	wind.position = Vector3.UP * 1.0
	wind.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	wind.emission_sphere_radius = b.vortex_radius
	Vfx.wind_trails(fighter, 6, b.vortex_radius, Vfx.AIR, b.vortex_time, Vector3.UP, 2.0)
	while _now() < _active_until and is_instance_valid(fighter) and not fighter.is_knocked_out:
		Vfx.swirl(fighter, fighter.global_position + Vector3.UP * randf_range(0.3, 1.9), b.vortex_radius, Vfx.AIR, 0.35, 0.15)
		await get_tree().create_timer(0.12, false, true).timeout
	if is_instance_valid(wind):
		wind.queue_free()


func status_text() -> String:
	return "Air Vortex" if _now() < _active_until else ""


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
