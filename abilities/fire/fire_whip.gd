extends ElementMove
## Fire Whip (K): a long whip of flame swept across the front, hitting
## everything in a wide arc.


func _cooldown_seconds() -> float:
	return (nums() as FireBalance).whip_cooldown


func _perform() -> void:
	var b: FireBalance = nums()
	var aim: Vector3 = fighter.aim_direction()
	fighter.face(aim)
	fighter.start_action(0.5, &"cleave", 0.3)
	if not await wait(0.12):
		return
	# Hit everyone in the arc.
	var chest: Vector3 = fighter.global_position + Vector3.UP * 1.1
	for target: Node3D in Melee.find_targets(fighter, chest, b.whip_range, chest):
		var to: Vector3 = target.global_position - fighter.global_position
		to.y = 0.0
		if to.length() > 0.3 and rad_to_deg(aim.angle_to(to.normalized())) > b.whip_angle * 0.5:
			continue
		var hit := Hit.new(scaled(b.whip_damage), fighter, Melee.push_away(fighter.global_position, target, b.whip_knockback, 1.5, aim))
		Hit.deliver(target, hit)
	# The whip sweeps from one side to the other.
	var steps: int = 9
	for i in steps:
		if not is_instance_valid(fighter):
			return
		var angle: float = deg_to_rad(lerpf(b.whip_angle * 0.5, -b.whip_angle * 0.5, float(i) / (steps - 1)))
		var hand: Vector3 = fighter.global_position + Vector3.UP * 1.3
		var tip: Vector3 = hand + aim.rotated(Vector3.UP, angle) * b.whip_range + Vector3.DOWN * 0.5
		var middle: Vector3 = hand.lerp(tip, 0.5) + Vector3.UP * 0.4
		Vfx.beam(fighter, hand, middle, 0.12, Vfx.FIRE, 0.22)
		Vfx.beam(fighter, middle, tip, 0.09, Vfx.FIRE_LIGHT, 0.22)
		Vfx.particles(fighter, tip, Vfx.FIRE, 6, 2.5, 0.3, -1.5, 0.08)
		if not await wait(0.02):
			return
	Vfx.flash(fighter, fighter.global_position + aim * 2.0 + Vector3.UP, Vfx.FIRE, 5.0, 8.0, 0.2)
