extends ElementMove
## Fire Stream (C): a roaring stream of flame pours from your hands for a
## moment, like a flamethrower. It follows your aim and sets everyone in it
## burning.

var _stream: Node3D = null


func _cooldown_seconds() -> float:
	return (nums() as FireBalance).stream_cooldown


func _perform() -> void:
	var b: FireBalance = nums()
	fighter.start_action(b.stream_time, &"cast", 0.35)
	_stream = Vfx.fire_stream(fighter, b.stream_range)
	var time: float = 0.0
	while time < b.stream_time:
		var aim: Vector3 = fighter.aim_direction()
		fighter.face(aim)
		if is_instance_valid(_stream):
			_stream.global_position = fighter.global_position + Vector3.UP * 1.25 + aim * 0.6
			_stream.look_at(_stream.global_position + aim, Vector3.UP)
		_burn_cone(b, aim)
		if not await wait(b.stream_tick):
			break
		time += b.stream_tick
	Vfx.stop_fire(_stream)
	_stream = null


## Everyone in the stream (a narrow cone in front) takes a little fire.
func _burn_cone(b: FireBalance, aim: Vector3) -> void:
	var chest: Vector3 = fighter.global_position + Vector3.UP * 1.1
	var done: Array[Node3D] = []
	for i in 3:
		var along: float = b.stream_range * (0.3 + i * 0.3)
		for target: Node3D in Melee.find_targets(fighter, chest + aim * along, 0.6 + along * 0.15, chest):
			if target in done:
				continue
			done.append(target)
			var hit := Hit.new(scaled(b.stream_damage_per_tick), fighter, aim * 1.0)
			hit.is_secondary = true
			hit.effects.append(Burn.new(fighter, 2.0, 2.0))
			Hit.deliver(target, hit)
