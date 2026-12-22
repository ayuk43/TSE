extends ElementMove
## Big Fireball (L): charges a growing ball of fire in the hands, then throws
## it. It explodes on impact and hurts everyone nearby.


func _cooldown_seconds() -> float:
	return (nums() as FireBalance).fireball_cooldown


func _perform() -> void:
	var b: FireBalance = nums()
	fighter.face(fighter.aim_direction())
	fighter.start_action(b.fireball_charge_time + 0.2, &"cast", 0.2)
	# A real ball of fire grows in front of the chest while charging.
	var ball := Node3D.new()
	fighter.add_child(ball)
	ball.position = Vector3.UP * 1.3
	var fire := Vfx.fireball(ball, 0.05, false)  # No smoke while held.
	var grow := ball.create_tween()
	grow.tween_method(func(r: float) -> void: Vfx.fireball_size(fire, r), 0.05, 0.55, b.fireball_charge_time)
	var held: float = 0.0
	while held < b.fireball_charge_time:
		if not await wait(0.05):
			Vfx.stop_fire(ball)
			return
		held += 0.05
		ball.position = Vector3.UP * 1.3 + fighter.aim_direction() * 0.9
	Vfx.stop_fire(ball)  # Its last flames and smoke finish in the air.
	var from: Vector3 = Bolt.muzzle(fighter, 1.0)
	var direction: Vector3 = Aim.direction(fighter, from, 30.0)
	Bolt.fire(fighter, from, direction, Bolt.Style.FIRE, 0.55, b.fireball_speed, 30.0,
			scaled(b.fireball_damage), 6.0, b.fireball_radius)
	Vfx.flash(fighter, from, Vfx.FIRE, 6.0, 8.0, 0.2)
