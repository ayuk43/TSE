extends ElementMove
## Air Slice (K): a thin, very fast blade of wind that cuts far ahead.


func _cooldown_seconds() -> float:
	return (nums() as AirBalance).slice_cooldown


func _perform() -> void:
	var b: AirBalance = nums()
	fighter.face(fighter.aim_direction())
	fighter.start_action(0.25, &"cast", 0.7)
	var from: Vector3 = Bolt.muzzle(fighter, 0.6)
	var direction: Vector3 = Aim.direction(fighter, from, b.slice_range)
	var blade := Bolt.fire(fighter, from, direction, Bolt.Style.AIR, 0.35, b.slice_speed, b.slice_range, scaled(b.slice_damage), 3.0)
	(blade.get_node("Mesh") as Node3D).scale = Vector3(2.6, 0.18, 0.7)  # Flat and wide: a blade.
	Vfx.swirl(fighter, from, 0.6, Vfx.AIR, 0.3, 0.1)
