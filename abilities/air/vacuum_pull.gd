extends ElementMove
## Vacuum Pull (C): you suck the air in toward you, dragging every enemy in
## front of you right up to your fists.

const CONE_DOT: float = 0.35  # About 70 degrees either side of your aim.


func _cooldown_seconds() -> float:
	return (nums() as AirBalance).pull_cooldown


func _perform() -> void:
	var b: AirBalance = nums()
	var aim: Vector3 = fighter.aim_direction()
	var flat: Vector3 = Vector3(aim.x, 0.0, aim.z).normalized()
	fighter.face(aim)
	fighter.start_action(0.5, &"cast", 0.3)
	var chest: Vector3 = fighter.global_position + Vector3.UP * 1.0
	# Wind streaks rushing IN toward the fighter.
	var far: Node3D = Node3D.new()
	get_tree().current_scene.add_child(far)
	far.global_position = chest + flat * b.pull_range
	Vfx.wind_trails(far, 7, 1.4, Vfx.AIR, 0.6, -flat, b.pull_range * 0.6)
	get_tree().create_timer(0.9).timeout.connect(far.queue_free)
	Vfx.swirl(fighter, fighter.global_position + flat * 1.2, 1.2, Vfx.AIR, 0.5, 0.6)
	var stop_at: Vector3 = fighter.global_position + flat * 1.3
	for target: Node3D in Melee.find_targets(fighter, chest, b.pull_range, chest):
		var to_target: Vector3 = target.global_position - fighter.global_position
		to_target.y = 0.0
		if to_target.length() > 0.1 and to_target.normalized().dot(flat) < CONE_DOT:
			continue
		var hit := Hit.new(scaled(b.pull_damage), fighter)
		hit.effects.append(Pull.new(fighter, stop_at, 18.0, 0.6))
		Hit.deliver(target, hit)
		Vfx.particles(fighter, target.global_position + Vector3.UP, Vfx.AIR, 14, 4.0, 0.4, 0.0, 0.12)
