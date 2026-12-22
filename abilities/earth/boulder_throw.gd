extends ElementMove
## Boulder Throw (L): rips a boulder out of the floor, lifts it, then hurls
## it. It shatters on impact and hurts everyone nearby.


func _cooldown_seconds() -> float:
	return (nums() as EarthBalance).boulder_cooldown


func _perform() -> void:
	var b: EarthBalance = nums()
	var aim: Vector3 = fighter.aim_direction()
	fighter.face(aim)
	fighter.start_action(b.boulder_lift_time + 0.25, &"slam", 0.0)
	var ground: Vector3 = fighter.global_position + aim * 1.4
	Vfx.dust(fighter, ground, 1.0, 20)
	var rock := MeshInstance3D.new()
	rock.mesh = VfxLook.rock_mesh()  # A real rock model, about 1.2 m across at this size.
	rock.material_override = VfxLook.rock_model_material()
	rock.scale = Vector3.ONE * 0.4
	fighter.get_tree().current_scene.add_child(rock)
	rock.global_position = ground + Vector3.DOWN * 0.6
	var lift := rock.create_tween().set_parallel(true)
	lift.tween_property(rock, "global_position", fighter.global_position + Vector3.UP * 2.4 + aim * 0.6, b.boulder_lift_time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	lift.tween_property(rock, "rotation", Vector3(2.0, 1.0, 0.5), b.boulder_lift_time)
	Player.shake_near(fighter, ground, 0.07, b.boulder_lift_time, 8.0)
	if not await wait(b.boulder_lift_time):
		rock.queue_free()
		return
	var from: Vector3 = rock.global_position
	rock.queue_free()
	var direction: Vector3 = Aim.direction(fighter, from, 30.0)
	Bolt.fire(fighter, from, direction, Bolt.Style.ROCK, 0.6, b.boulder_speed, 30.0,
			scaled(b.boulder_damage), 6.0, b.boulder_radius)
