extends ElementMove
## Geyser (C): the ground bubbles under your target, then a pillar of water
## blasts up out of it, throwing them into the air and soaking them.


func _cooldown_seconds() -> float:
	return (nums() as WaterBalance).geyser_cooldown


func _perform() -> void:
	var b: WaterBalance = nums()
	var aim: Vector3 = fighter.aim_direction()
	fighter.face(aim)
	fighter.start_action(0.4, &"cast", 0.3)
	var target: Node3D = Aim.target_in_cone(fighter, aim, b.geyser_range, 30.0)
	var spot: Vector3
	if target:
		spot = target.global_position
	else:
		spot = fighter.global_position + Vector3(aim.x, 0.0, aim.z).normalized() * b.geyser_range * 0.6
	spot.y = fighter.global_position.y if fighter.is_on_floor() else spot.y
	# Warning: a dark wet patch and bubbles.
	Vfx.ground_circle(fighter, spot + Vector3.UP * 0.05, 1.6, Vfx.WATER, b.geyser_delay + 0.1, 0.5)
	Vfx.particles(fighter, spot + Vector3.UP * 0.1, Vfx.WATER, 20, 2.5, b.geyser_delay, -6.0, 0.14, Vector3.UP, 25.0)
	if not await wait(b.geyser_delay):
		return
	_spout(spot)
	for hit_target: Node3D in Melee.find_targets(fighter, spot + Vector3.UP * 0.8, 1.7, spot + Vector3.UP * 0.8):
		var hit := Hit.new(scaled(b.geyser_damage), fighter, Vector3.UP * b.geyser_launch)
		hit.effects.append(Soaked.new(fighter, 3.0, 0.8))
		Hit.deliver(hit_target, hit)


## The water pillar: a wobbling column that shoots up, hangs, then falls apart.
func _spout(spot: Vector3) -> void:
	var holder := Node3D.new()
	get_tree().current_scene.add_child(holder)
	holder.global_position = spot
	var column := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius = 0.75
	shape.bottom_radius = 1.0
	shape.height = 1.0
	shape.radial_segments = 20
	shape.rings = 8
	column.mesh = shape
	column.material_override = VfxLook.water_material(0.7, Color(0.3, 0.65, 1.0), 0.6)
	column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(column)
	column.scale = Vector3(1.0, 0.1, 1.0)
	column.position = Vector3.UP * 0.05
	var height: float = 5.5
	var tween := holder.create_tween()
	tween.set_parallel(true)
	tween.tween_property(column, "scale", Vector3(1.0, height, 1.0), 0.18).set_ease(Tween.EASE_OUT)
	tween.tween_property(column, "position:y", height * 0.5, 0.18).set_ease(Tween.EASE_OUT)
	tween.chain().tween_interval(0.35)
	tween.chain().tween_property(column, "scale", Vector3(0.3, 0.2, 0.3), 0.45).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(column, "position:y", 0.1, 0.45).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(holder.queue_free)
	# Spray at the top and splashes at the bottom.
	for i in 3:
		Vfx.sheet(fighter, spot + Vector3.UP * (0.6 + i * 2.2), Vfx.FLIPBOOKS + "splash_white.png", Vector2i(4, 4), 3.0 - i * 0.4, 0.55, Color(0.75, 0.9, 1.0))
	Vfx.particles(fighter, spot + Vector3.UP * height, Vfx.WATER, 40, 7.0, 1.1, -14.0, 0.16, Vector3.UP, 60.0)
	Vfx.particles(fighter, spot + Vector3.UP * 0.2, Vfx.WATER, 30, 5.0, 0.7, -12.0, 0.14, Vector3.UP, 80.0)
