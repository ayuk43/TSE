extends ElementMove
## Earthquake (R, ultimate): slam the ground so hard that everyone standing on
## it nearby is damaged and stunned. Enemies in the air escape it.


func _perform() -> void:
	var b: EarthBalance = nums()
	fighter.start_action(0.7, &"slam", 0.0)
	if not await wait(0.3):
		return
	var center: Vector3 = fighter.global_position
	Player.shake_near(fighter, center, 0.45, 1.2, b.quake_radius * 2.0)
	for hit_target: Node3D in Melee.find_targets(fighter, center + Vector3.UP, b.quake_radius, center + Vector3.UP * 3.0, true):
		if hit_target is TerrainPiece:
			continue  # Walls and rocks (including your own Earth Wall) are left standing.
		if hit_target is CharacterBody3D and not (hit_target as CharacterBody3D).is_on_floor():
			continue  # In the air: the quake can't reach them.
		var hit := Hit.new(scaled(b.quake_damage), fighter, Vector3.UP * 3.0)
		hit.is_finisher = true
		hit.effects.append(Stun.new(fighter, b.quake_stun))
		Hit.deliver(hit_target, hit)
	# Rings of dust and jagged rock spikes bursting up, rolling outward.
	for ring in 4:
		var r: float = b.quake_radius * (ring + 1) / 4.0
		Vfx.ground_circle(fighter, center, r, Vfx.EARTH, 0.5, 0.35)
		for i in 8 + ring * 4:
			var angle: float = TAU * i / (8 + ring * 4)
			var spot: Vector3 = center + Vector3(sin(angle), 0.0, cos(angle)) * r
			Vfx.dust(fighter, spot, 0.8, 6)
			if randf() < 0.55:
				Vfx.rock_spike(fighter, spot, randf_range(0.6, 1.4) * (1.0 - ring * 0.15), Vector3(sin(angle), 0.0, cos(angle)))
		if not await wait(0.08):
			return
