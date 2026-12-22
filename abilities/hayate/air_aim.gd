class_name AirAim
## Aiming help for Hayate's projectiles: on the ground they fly flat; when she is
## up in the air they angle down toward the floor ahead, so she can attack
## from above.


## Direction for a projectile fired by `fighter` from `from`.
static func direction(fighter: Player, from: Vector3, ground_distance: float = 8.0) -> Vector3:
	var flat: Vector3 = fighter.aim_direction()
	if from.y < 2.2:
		return flat
	var target: Vector3 = Vector3(from.x, 1.0, from.z) + flat * ground_distance
	return (target - from).normalized()
