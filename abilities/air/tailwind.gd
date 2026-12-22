extends ElementMove
## Tailwind (V): the wind gathers at your back and carries you, making you
## run much faster for a few seconds.

var _time_left: float = 0.0
var _trails: Node3D = null


func _cooldown_seconds() -> float:
	return (nums() as AirBalance).tailwind_cooldown


func _perform() -> void:
	var b: AirBalance = nums()
	_time_left = b.tailwind_time
	Vfx.swirl(fighter, fighter.global_position, 1.4, Vfx.AIR, 0.5, 0.4)
	Vfx.dust(fighter, fighter.global_position, 1.6, 18)
	if is_instance_valid(_trails):
		_trails.queue_free()
	_trails = Vfx.wind_trails(fighter, 4, 0.6, Vfx.AIR, b.tailwind_time, Vector3.UP, 2.2)


## The Player multiplies its walking speed by this.
func speed_multiplier() -> float:
	if _time_left > 0.0 and fighter:
		return (nums() as AirBalance).tailwind_speed
	return 1.0


func _physics_process(delta: float) -> void:
	if _time_left > 0.0:
		_time_left -= delta
		if fighter and fighter.is_knocked_out:
			_time_left = 0.0
		if _time_left <= 0.0 and is_instance_valid(_trails):
			_trails.queue_free()


func status_text() -> String:
	return "%s: faster (%.1fs)" % [move_name, _time_left] if _time_left > 0.0 else ""
