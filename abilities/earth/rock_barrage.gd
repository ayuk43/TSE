extends ElementMove
## Rock Barrage (C): jagged rocks tear up out of the ground around you, hang
## in the air, then fly one after another at where you aim.


func _cooldown_seconds() -> float:
	return (nums() as EarthBalance).barrage_cooldown


func _perform() -> void:
	var b: EarthBalance = nums()
	var aim: Vector3 = fighter.aim_direction()
	fighter.face(aim)
	fighter.start_action(0.45 + b.barrage_count * 0.1, &"cast", 0.25)
	var side: Vector3 = Vector3.UP.cross(aim).normalized()
	var rocks: Array[MeshInstance3D] = []
	for i in b.barrage_count:
		var across: float = (i - (b.barrage_count - 1) * 0.5) * 0.75
		var spot: Vector3 = fighter.global_position + side * across - aim * 0.3
		var rock := RockShapes.rock(Vector3.ONE * randf_range(0.42, 0.6))
		get_tree().current_scene.add_child(rock)
		rock.global_position = spot
		var lift := rock.create_tween()
		lift.tween_property(rock, "global_position:y", spot.y + 1.6 + randf_range(0.0, 0.5) + absf(across) * -0.15 + 0.3, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		rock.create_tween().set_loops().tween_property(rock, "rotation", Vector3(randf(), randf(), randf()) * 2.0, 0.6).as_relative()
		Vfx.debris(fighter, spot, Vfx.EARTH, 5, 0.18, 1.0)
		rocks.append(rock)
	Vfx.dust(fighter, fighter.global_position, 1.8, 20)
	if not await wait(0.4):
		_drop(rocks)
		return
	for rock in rocks:
		if not is_instance_valid(rock):
			continue
		var from: Vector3 = rock.global_position
		var direction: Vector3 = Aim.direction(fighter, from, b.barrage_range + 4.0)
		rock.queue_free()
		Bolt.fire(fighter, from, direction, Bolt.Style.ROCK, 0.28, b.barrage_speed, b.barrage_range,
				scaled(b.barrage_damage), 4.0, 0.0)
		if not await wait(0.1):
			break
	_drop(rocks)


func _drop(rocks: Array[MeshInstance3D]) -> void:
	for rock in rocks:
		if is_instance_valid(rock):
			var fall := rock.create_tween()
			fall.tween_property(rock, "global_position:y", rock.global_position.y - 3.0, 0.4).set_ease(Tween.EASE_IN)
			fall.tween_callback(rock.queue_free)
