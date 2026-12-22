class_name DriveMove
extends ElementMove
## A movement ability that carries the fighter (a dash, a slide, a surf). Call
## drive() from _perform(); override _while_driving / _after_drive for effects.

var _driving: bool = false
var _time: float = 0.0
var _length: float = 0.0
var _velocity: Vector3
var _already_hit: Array[Node3D] = []
var _direction: Vector3


## Moves `distance` metres over `seconds` along `direction` (plus `rise` m/s up).
func drive(distance: float, seconds: float, pose: StringName = &"dash", rise: float = 0.0) -> void:
	var direction: Vector3 = fighter.input_direction()
	if direction == Vector3.ZERO:
		direction = fighter.aim_direction()
	_direction = Vector3(direction.x, 0.0, direction.z).normalized()
	fighter.face(_direction)
	fighter.start_action(seconds, pose, 1.0, true)
	_length = seconds
	_time = 0.0
	_velocity = _direction * (distance / maxf(seconds, 0.01)) + Vector3.UP * rise
	_already_hit.clear()
	_driving = true


func _physics_process(delta: float) -> void:
	if not _driving:
		return
	_time += delta
	fighter.velocity = _velocity
	if rise_uses_gravity() and not fighter.is_on_floor():
		_velocity.y -= 9.8 * delta * 0.5
	fighter.move_and_slide()
	_while_driving(delta)
	if _time >= _length or fighter.is_knocked_out:
		_driving = false
		fighter.end_action()
		fighter.velocity = Vector3(_direction.x, 0.0, _direction.z) * fighter.move_speed
		_after_drive()


## Targets touched this frame that weren't hit yet during this drive.
func new_targets_touching(radius: float) -> Array[Node3D]:
	var found: Array[Node3D] = []
	var chest: Vector3 = fighter.global_position + Vector3.UP * 1.0
	for target: Node3D in Melee.find_targets(fighter, chest, radius, chest):
		if target in _already_hit:
			continue
		_already_hit.append(target)
		found.append(target)
	return found


func rise_uses_gravity() -> bool:
	return false


func _while_driving(_delta: float) -> void:
	pass


func _after_drive() -> void:
	pass
