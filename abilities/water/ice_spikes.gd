extends ElementMove
## Ice Spikes (K): shoots a fan of ice spikes forward. Each one that hits
## slows the target for a moment.


func _cooldown_seconds() -> float:
	return (nums() as WaterBalance).spike_cooldown


func _perform() -> void:
	var b: WaterBalance = nums()
	fighter.face(fighter.aim_direction())
	fighter.start_action(0.3, &"cast", 0.5)
	if not await wait(0.08):
		return
	var from: Vector3 = Bolt.muzzle(fighter, 0.6)
	var center: Vector3 = Aim.direction(fighter, from, b.spike_range)
	for i in b.spike_count:
		var offset: float = (i - (b.spike_count - 1) * 0.5) * b.spike_spread
		var direction: Vector3 = center.rotated(Vector3.UP, deg_to_rad(offset))
		var spike := Bolt.fire(fighter, from, direction, Bolt.Style.ICE, 0.16, b.spike_speed, b.spike_range, scaled(b.spike_damage), 1.0)
		spike.make_effects = func() -> Array: return [Slow.new(fighter, b.spike_slow_time, b.spike_slow_factor)]
	Vfx.particles(fighter, from, Vfx.ICE, 16, 3.0, 0.4, 2.0, 0.06, center, 30.0)
