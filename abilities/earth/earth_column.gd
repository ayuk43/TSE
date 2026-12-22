extends ElementMove
## Earth Column (K): a pillar of rock bursts out of the ground under the
## nearest enemy in front (or the ground ahead), launching them into the air.


func _cooldown_seconds() -> float:
	return (nums() as EarthBalance).column_cooldown


func _perform() -> void:
	var b: EarthBalance = nums()
	var aim: Vector3 = fighter.aim_direction()
	fighter.face(aim)
	fighter.start_action(0.4, &"slam", 0.0)
	var target: Node3D = Aim.target_in_cone(fighter, aim, b.column_range, 40.0)
	var spot: Vector3 = target.global_position if target else fighter.global_position + aim * b.column_range * 0.6
	spot.y = fighter.global_position.y
	# Warning: the ground cracks first.
	Vfx.ground_circle(fighter, spot, b.column_radius, Vfx.EARTH_LIGHT, b.column_delay + 0.1, 0.5)
	Vfx.particles(fighter, spot + Vector3.UP * 0.1, Vfx.DUST, 12, 1.5, 0.5, 2.0, 0.12, Vector3.UP, 60.0)
	if not await wait(b.column_delay):
		return
	_raise_pillar(spot, b.column_radius)
	Vfx.dust(fighter, spot, b.column_radius * 1.5, 30)
	Player.shake_near(fighter, spot, 0.15, 0.3, 15.0)
	var center: Vector3 = spot + Vector3.UP * 0.8
	for hit_target: Node3D in Melee.find_targets(fighter, center, b.column_radius + 0.4, center + Vector3.UP * 2.0):
		var hit := Hit.new(scaled(b.column_damage), fighter, Vector3.UP * b.column_launch)
		Hit.deliver(hit_target, hit)


## A stone pillar that shoots up, stays a moment, then sinks back.
func _raise_pillar(spot: Vector3, radius: float) -> void:
	# A rough spire of stone (one tall rock with a couple more wedged against it).
	var pillar := RockShapes.rock(Vector3(radius * 2.0, 3.2, radius * 1.8), null, 0.3)
	for i in 3:
		var side := RockShapes.rock(Vector3(radius * 1.1, randf_range(1.2, 2.0), radius), null, 0.6)
		var angle: float = TAU * i / 3.0 + randf() * 0.8
		side.scale /= pillar.scale  # Children inherit the spire's scale.
		side.position = Vector3(sin(angle) * 0.45, randf_range(-0.45, -0.2), cos(angle) * 0.45)
		side.rotation = Vector3(randf_range(-0.3, 0.3), randf() * TAU, randf_range(-0.3, 0.3))
		pillar.add_child(side)
	fighter.get_tree().current_scene.add_child(pillar)
	pillar.global_position = spot + Vector3.DOWN * 1.5
	pillar.rotation.y = randf() * TAU
	var tween := pillar.create_tween()
	tween.tween_property(pillar, "global_position:y", spot.y + 1.5, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_interval(1.0)
	tween.tween_property(pillar, "global_position:y", spot.y - 1.6, 0.5).set_ease(Tween.EASE_IN)
	tween.tween_callback(pillar.queue_free)
