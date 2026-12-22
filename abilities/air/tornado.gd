extends ElementMove
## Tornado (L): a spinning tornado travels forward. Whoever it catches is
## lifted into the air, held for a moment, then thrown.


func _cooldown_seconds() -> float:
	return (nums() as AirBalance).tornado_cooldown


func _perform() -> void:
	var b: AirBalance = nums()
	var aim: Vector3 = fighter.aim_direction()
	fighter.face(aim)
	fighter.start_action(0.35, &"spin", 0.4)
	var twister := Sweeper.create(fighter, fighter.global_position + aim * 1.2, aim, b.tornado_speed, b.tornado_time, 1.3)
	# Looks: stacked spinning rings that widen toward the top, and dust at the base.
	var spinner := Node3D.new()
	twister.add_child(spinner)
	for i in 7:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		var r: float = lerpf(0.35, 1.3, i / 6.0)
		torus.inner_radius = r * 0.78
		torus.outer_radius = r
		torus.rings = 20
		torus.ring_segments = 5
		ring.mesh = torus
		ring.material_override = Vfx.glow_material(Vfx.AIR, lerpf(0.55, 0.25, i / 6.0))
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.position = Vector3(sin(i) * 0.15, 0.25 + i * 0.4, cos(i) * 0.15)
		ring.rotation = Vector3(0.15 * sin(i * 2.0), 0.0, 0.15 * cos(i * 2.0))
		spinner.add_child(ring)
	Vfx.wind_trails(twister, 8, 1.1, Vfx.AIR, 0.0, Vector3.UP, 2.5)  # Curling wind streaks.
	var dust := Vfx.trail(twister, Vfx.DUST, 0.14, 30, 0.6, -1.0)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = 0.8
	var spin := spinner.create_tween().set_loops()
	spin.tween_property(spinner, "rotation:y", TAU, 0.35).from(0.0)
	twister.on_touch = func(target: Node3D) -> void: _catch(target, aim, b)


## Lift the target, hold it in the air, then throw it forward.
func _catch(target: Node3D, aim: Vector3, b: AirBalance) -> void:
	var lift := Hit.new(scaled(b.tornado_damage), fighter, Vector3.UP * b.tornado_lift)
	lift.effects.append(Stun.new(fighter, b.tornado_hold_time + 0.2))
	Hit.deliver(target, lift)
	Vfx.swirl(target, target.global_position + Vector3.UP, 1.2, Vfx.AIR, b.tornado_hold_time, 0.4)
	await get_tree().create_timer(b.tornado_hold_time, false, true).timeout
	if not is_instance_valid(target) or not is_instance_valid(fighter):
		return
	var throw := Hit.new(scaled(b.tornado_throw_damage), fighter, aim * b.tornado_throw + Vector3.UP * 3.0)
	throw.is_secondary = true
	throw.is_finisher = true
	Hit.deliver(target, throw)
	Vfx.particles(target, target.global_position + Vector3.UP, Vfx.AIR, 20, 5.0, 0.4, 0.0, 0.1)
