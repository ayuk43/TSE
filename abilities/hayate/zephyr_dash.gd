extends Move
## Hayate's movement ability (Shift): a quick dash that passes through enemies,
## dealing 6 to each one passed. Press Shift again within 1 s for a second dash.

@export var damage: float = 6.0
@export var distance: float = 5.0
@export var duration: float = 0.15
@export var second_dash_window: float = 1.0
@export var hit_radius: float = 1.0

var _dashing: bool = false
var _time: float = 0.0
var _direction: Vector3
var _already_hit: Array[Node3D] = []
var _second_ready_for: float = 0.0  # Seconds left to use the second dash.
var _saved_mask: int = 0


## The second press (within the window) starts the second dash.
func use() -> bool:
	if _second_ready_for > 0.0 and not _dashing and fighter.can_act():
		_second_ready_for = 0.0
		_start_dash()
		return true
	return super()


func _perform() -> void:
	_start_dash()
	_second_ready_for = second_dash_window


func _start_dash() -> void:
	var direction: Vector3 = fighter.input_direction()
	if direction == Vector3.ZERO:
		direction = fighter.aim_direction()
	_direction = direction.normalized()
	fighter.face(_direction)
	fighter.start_action(duration, &"dash", 1.0, true)
	_time = 0.0
	_already_hit.clear()
	_saved_mask = fighter.collision_mask
	fighter.collision_mask = Melee.WALL_MASK  # Pass through fighters and dummies (walls still stop her).
	_dashing = true
	Vfx.burst(fighter, fighter.global_position + Vector3.UP * 1.0, 0.6, Vfx.AIR, 0.2)


func hud_status() -> String:
	return "Again! %.1fs" % _second_ready_for if _second_ready_for > 0.0 else super()


func _physics_process(delta: float) -> void:
	if _second_ready_for > 0.0 and not _dashing:
		_second_ready_for = maxf(_second_ready_for - delta, 0.0)
	if not _dashing:
		return
	_time += delta
	var before: Vector3 = fighter.global_position
	fighter.velocity = _direction * (distance / duration)
	fighter.move_and_slide()
	Vfx.beam(fighter, before + Vector3.UP * 1.0, fighter.global_position + Vector3.UP * 1.0, 0.12, Vfx.AIR, 0.25)
	var chest: Vector3 = fighter.global_position + Vector3.UP * 1.0
	for target: Node3D in Melee.find_targets(fighter, chest, hit_radius, chest):
		if target in _already_hit or not target is CharacterBody3D:
			continue
		_already_hit.append(target)
		Hit.deliver(target, Hit.new(scaled(damage), fighter))
	if _time >= duration or fighter.is_knocked_out:
		_dashing = false
		fighter.collision_mask = _saved_mask
		fighter.end_action()
		fighter.velocity = _direction * fighter.move_speed
