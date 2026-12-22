extends RideMove
## Earth Surf (hold Shift): ride a slab of stone while a ridge of rock bursts up
## out of the ground under it, lifting you higher as you go. Steer with WASD;
## let go of Shift to stop. Anyone in the way gets run over. The ridge stays
## for a few seconds (it's solid: stand on it, hide behind it), then sinks.

var _slab_look: MeshInstance3D = null


func _cooldown_seconds() -> float:
	return (nums() as EarthBalance).surf_cooldown


func _ride_numbers() -> Dictionary:
	var b: EarthBalance = nums()
	return {speed = b.surf_speed, max_time = b.surf_max_time, rise_speed = b.surf_rise_speed,
			max_height = b.surf_max_height, track_life = b.surf_track_life}


func _pose() -> StringName:
	return &"surf"


func _on_ride_start() -> void:
	_slab_look = RockShapes.rock(Vector3(1.2, 0.4, 1.9))  # The rough slab you stand on.
	fighter.add_child(_slab_look)
	_slab_look.position = Vector3(0.0, 0.1, 0.0)
	_slab_look.rotation.y = fighter.get_node("Model").rotation.y
	Vfx.dust(fighter, fighter.global_position, 1.2, 16)
	Player.shake_near(fighter, fighter.global_position, 0.1, 0.25, 10.0)


func _while_riding(_delta: float) -> void:
	var b: EarthBalance = nums()
	if is_instance_valid(_slab_look):
		_slab_look.rotation.y = fighter.get_node("Model").rotation.y
	for target: Node3D in new_targets_touching(1.2):
		var side: Vector3 = Melee.push_away(fighter.global_position, target, 6.0, 3.0, _heading)
		Hit.deliver(target, Hit.new(scaled(b.surf_damage), fighter, side))


func _on_ride_end() -> void:
	if is_instance_valid(_slab_look):
		Vfx.debris(fighter, _slab_look.global_position, Vfx.EARTH_LIGHT, 8, 0.25, 1.2)
		_slab_look.queue_free()
	_slab_look = null


func _build_segment(a: Vector3, b: Vector3, ground: float) -> Node3D:
	# A solid block from below the floor up to the feet, so it reads as rock
	# pushed up out of the ground.
	var depth: float = maxf(b.y - ground, 0.0) + 0.8
	var look := MeshInstance3D.new()
	look.material_override = VfxLook.rock_material()
	var piece := _slab(a, b, 1.3, depth, look)
	# Rough broken stone instead of the neat box (the box stays as the solid part).
	var size: Vector3 = (look.mesh as BoxMesh).size
	look.mesh = RockShapes.chunk()
	look.scale = Vector3(size.x * randf_range(1.1, 1.35), size.y * 1.05, size.z * randf_range(1.2, 1.5))
	look.rotation.z = randf_range(-0.12, 0.12)
	# Bursts up out of the ground.
	look.position = Vector3.DOWN * minf(depth, 1.5)
	look.create_tween().tween_property(look, "position", Vector3.ZERO, 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	var foot := Vector3(b.x, ground, b.z)
	Vfx.particles(fighter, foot + Vector3.UP * 0.1, Vfx.DUST, 6, 2.5, 0.6, 3.0, 0.14, Vector3.UP, 60.0)
	if randf() < 0.35:
		Vfx.debris(fighter, foot + Vector3.UP * 0.2, Vfx.EARTH_LIGHT, 3, 0.18, 1.0)
	return piece


func _take_down(piece: Node3D) -> void:
	(piece as CollisionObject3D).collision_layer = 0
	Vfx.dust(piece, Vector3(piece.global_position.x, _start_height, piece.global_position.z), 0.8, 6)
	var tween := piece.create_tween()
	tween.tween_property(piece, "global_position:y", piece.global_position.y - 4.0, 0.7).set_ease(Tween.EASE_IN)
	tween.tween_callback(piece.queue_free)
