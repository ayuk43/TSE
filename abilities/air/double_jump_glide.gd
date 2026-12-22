extends ElementMove
## Double Jump + Glide (Shift): a burst of wind throws you up (a second jump if
## you're already in the air), then you glide down slowly (hold Space to rise).


func _cooldown_seconds() -> float:
	return (nums() as AirBalance).glide_cooldown


func can_use() -> bool:
	# Usable mid-air and mid-glide: that's the point of it.
	return fighter.cooldowns.is_ready(slot_id()) and not fighter.is_busy() and not fighter.is_blocking and fighter.can_act()


func _perform() -> void:
	var b: AirBalance = nums()
	var direction: Vector3 = fighter.input_direction()
	if direction == Vector3.ZERO:
		direction = fighter.aim_direction()
	fighter.velocity.y = b.air_jump_speed
	fighter.velocity += direction.normalized() * b.air_jump_forward
	fighter.start_flight(b.glide_time)
	Vfx.swirl(fighter, fighter.global_position + Vector3.UP * 0.1, 1.0, Vfx.AIR, 0.4, 0.2)
	Vfx.particles(fighter, fighter.global_position, Vfx.AIR, 24, 4.0, 0.4, 0.0, 0.08, Vector3.DOWN, 60.0)
	var trail := Vfx.trail(fighter, Color(0.9, 0.92, 1.0), 0.07, 40, 0.5)
	trail.position = Vector3.UP * 1.0
	Vfx.wind_trails(fighter, 4, 0.6, Vfx.AIR, b.glide_time, Vector3.UP, 2.0)  # Air rushing past.
	await get_tree().create_timer(b.glide_time, false, true).timeout
	if is_instance_valid(trail):
		trail.queue_free()
