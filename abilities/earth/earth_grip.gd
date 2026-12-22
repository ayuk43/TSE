extends ElementMove
## Earth Grip (V): two jagged jaws of rock burst out of the ground on either
## side of your target and slam shut on them, holding them in place.


func _cooldown_seconds() -> float:
	return (nums() as EarthBalance).grip_cooldown


func _perform() -> void:
	var b: EarthBalance = nums()
	var aim: Vector3 = fighter.aim_direction()
	fighter.face(aim)
	fighter.start_action(0.4, &"cast", 0.25)
	var target: Node3D = Aim.target_in_cone(fighter, aim, b.grip_range, 30.0)
	var spot: Vector3
	if target:
		spot = target.global_position
	else:
		spot = fighter.global_position + Vector3(aim.x, 0.0, aim.z).normalized() * b.grip_range * 0.6
	# A crack runs along the ground to the spot first.
	Vfx.dust(fighter, spot, 1.2, 16)
	if not await wait(0.15):
		return
	var hold: float = b.grip_stun
	var hit_any: bool = false
	for hit_target: Node3D in Melee.find_targets(fighter, spot + Vector3.UP * 0.8, 1.4, spot + Vector3.UP * 0.8):
		var hit := Hit.new(scaled(b.grip_damage), fighter)
		hit.effects.append(Stun.new(fighter, b.grip_stun))
		Hit.deliver(hit_target, hit)
		if not hit_any:
			spot = hit_target.global_position
			hit_any = true
	_jaws(spot, aim, hold if hit_any else 0.5)


## Two leaning rock jaws (plus a few small shards) that rise and lean inward.
func _jaws(spot: Vector3, aim: Vector3, hold: float) -> void:
	var side: Vector3 = Vector3.UP.cross(aim).normalized()
	for s: float in [-1.0, 1.0]:
		# The rock sits in a pivot so it can lean without losing its size.
		var pivot := Node3D.new()
		get_tree().current_scene.add_child(pivot)
		var jaw := RockShapes.rock(Vector3(1.3, 3.0, 1.7), null, 0.5)
		jaw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		pivot.add_child(jaw)
		jaw.position = Vector3.UP * 1.0
		var base: Vector3 = spot + side * s * 1.25
		pivot.global_position = base + Vector3.DOWN * 2.6
		pivot.look_at(pivot.global_position + aim * Vector3(1, 0, 1) + Vector3(0.001, 0, 0), Vector3.UP)
		var tween := pivot.create_tween()
		tween.set_parallel(true)
		tween.tween_property(pivot, "global_position", base + Vector3.DOWN * 0.5, 0.14).set_ease(Tween.EASE_OUT)
		tween.tween_property(pivot, "rotation:z", s * 0.5, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tween.chain().tween_interval(hold)
		tween.chain().tween_property(pivot, "global_position:y", base.y - 3.0, 0.5).set_ease(Tween.EASE_IN)
		tween.chain().tween_callback(pivot.queue_free)
		for i in 2:
			Vfx.rock_spike(fighter, base + side * s * 0.6 + aim * randf_range(-0.7, 0.7), randf_range(0.5, 0.8), side * s, hold)
	Vfx.debris(fighter, spot + Vector3.UP * 0.5, Vfx.EARTH, 12, 0.22, 2.0)
	Vfx.dust(fighter, spot, 2.0, 30)
