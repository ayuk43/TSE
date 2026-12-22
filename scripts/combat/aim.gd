class_name Aim
## Aim help: finds the nearest enemy roughly in front, so attacks lean toward
## it. Makes fast fights playable with a mouse (and the bot uses it too).


## The nearest fighter or dummy within `max_range` and `max_angle` degrees of
## `direction` (flat), or null.
static func target_in_cone(fighter: Player, direction: Vector3, max_range: float, max_angle: float = 25.0) -> Node3D:
	var best: Node3D = null
	var best_distance: float = INF
	var flat_aim := Vector3(direction.x, 0.0, direction.z).normalized()
	for node: Node in fighter.get_tree().get_nodes_in_group(&"hittable"):
		var target := node as Node3D
		if target == null or target == fighter or not target.is_inside_tree():
			continue
		if "is_knocked_out" in target and target.is_knocked_out:
			continue
		var to: Vector3 = target.global_position - fighter.global_position
		var distance: float = to.length()
		if distance > max_range or distance < 0.01:
			continue
		var flat_to := Vector3(to.x, 0.0, to.z).normalized()
		if rad_to_deg(flat_aim.angle_to(flat_to)) > max_angle:
			continue
		if distance < best_distance:
			best_distance = distance
			best = target
	return best


## A direction from `from` toward the enemy in front (chest height), or the
## plain aim if there is none.
static func direction(fighter: Player, from: Vector3, max_range: float, max_angle: float = 20.0) -> Vector3:
	var aim: Vector3 = fighter.aim_direction()
	var target: Node3D = target_in_cone(fighter, aim, max_range, max_angle)
	if target == null:
		return AirAim.direction(fighter, from)
	return (target.global_position + Vector3.UP * 1.1 - from).normalized()
