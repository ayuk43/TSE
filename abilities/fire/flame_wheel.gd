extends ElementMove
## Flame Wheel (V): you kick a spinning wheel of fire that rolls along the
## ground, burning everything it passes through, and bursts at the end.


func _cooldown_seconds() -> float:
	return (nums() as FireBalance).wheel_cooldown


func _perform() -> void:
	var b: FireBalance = nums()
	var aim: Vector3 = fighter.aim_direction()
	fighter.face(aim)
	fighter.start_action(0.35, &"cast", 0.3)
	var start: Vector3 = fighter.global_position + aim * 1.0
	var wheel := Sweeper.create(fighter, start, aim, b.wheel_speed, b.wheel_range / b.wheel_speed, 1.3)
	# The look: a ring of flame standing on its edge, spinning as it rolls.
	var spinner := Node3D.new()
	wheel.add_child(spinner)
	spinner.position = Vector3.UP * 1.0
	for i in 8:
		var angle: float = TAU * i / 8.0
		var spot := Node3D.new()
		spinner.add_child(spot)
		spot.position = Vector3(0.0, sin(angle), cos(angle)) * 0.85
		Vfx.fireball(spot, 0.3)
	var core := Vfx.fireball(spinner, 0.4)
	core.position = Vector3.ZERO
	spinner.create_tween().set_loops().tween_property(spinner, "rotation:x", -TAU, 0.35).as_relative()
	wheel.on_touch = func(target: Node3D) -> void:
		var hit := Hit.new(scaled(b.wheel_damage), fighter, Melee.push_away(wheel.global_position, target, 6.0, 3.0, aim))
		hit.effects.append(Burn.new(fighter, 3.0, 3.0))
		Hit.deliver(target, hit)
	wheel.on_end = func() -> void:
		Vfx.burst(wheel, wheel.global_position + Vector3.UP, 1.6, Vfx.FIRE)
		Vfx.leave_trails(wheel)
	Vfx.flash(fighter, start + Vector3.UP, Vfx.FIRE, 5.0, 6.0, 0.2)
