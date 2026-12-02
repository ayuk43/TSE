extends Move
## Nerissa's movement ability (Shift): slides along a stream of water (the way
## you move, or where you aim if standing still). Press Shift again during the
## glide to change direction once. Faster on frozen floor.

@export var speed: float = 12.0        ## m/s
@export var duration: float = 0.8
@export var ice_speed_bonus: float = 1.4  ## Speed multiplier on frozen floor.

var _gliding: bool = false
var _time: float = 0.0
var _direction: Vector3
var _redirected: bool = false
var _last_point: Vector3


## A second press during the glide changes direction (once) instead of starting a new glide.
func use() -> bool:
	if _gliding:
		if _redirected:
			return false
		_redirected = true
		_direction = _wanted_direction()
		fighter.face(_direction)
		Vfx.burst(fighter, fighter.global_position + Vector3.UP * 0.4, 0.6, Vfx.WATER_LIGHT, 0.2)
		return true
	return super()


func _perform() -> void:
	_direction = _wanted_direction()
	fighter.face(_direction)
	fighter.start_action(duration, &"dash", 1.0, true)  # The move drives movement.
	_time = 0.0
	_redirected = false
	_last_point = fighter.global_position
	_gliding = true


func _wanted_direction() -> Vector3:
	var direction: Vector3 = fighter.input_direction()
	if direction == Vector3.ZERO:
		direction = fighter.aim_direction()
	return direction.normalized()


func is_gliding() -> bool:
	return _gliding


func _physics_process(delta: float) -> void:
	if not _gliding:
		return
	_time += delta
	var current: float = speed * (ice_speed_bonus if fighter.is_on_ice() else 1.0)
	fighter.velocity = _direction * current
	fighter.move_and_slide()
	# A short-lived water stream under her.
	if fighter.global_position.distance_to(_last_point) > 0.6:
		Vfx.ground_strip(fighter, _last_point, fighter.global_position, 0.7, Vfx.WATER, 0.8)
		DamageZone.extinguish_in_sphere(fighter, fighter.global_position, 1.0)
		_last_point = fighter.global_position
	if _time >= duration or fighter.is_knocked_out:
		_gliding = false
		fighter.end_action()
		fighter.velocity = _direction * fighter.move_speed  # Keep some momentum.
