extends Move
## Homura's movement ability (Shift): a quick burst forward (in the direction you
## are moving, or where you aim if standing still). Hits anyone she passes for
## 8 damage and leaves a fire trail that adds Burn to anyone standing in it for 2 s.

@export var damage: float = 8.0
@export var distance: float = 6.0   ## m
@export var duration: float = 0.2   ## Seconds the burst takes.
@export var hit_radius: float = 1.0
@export var knockback: float = 3.0
@export_group("Fire trail")
@export var trail_lifetime: float = 2.0
@export var trail_width: float = 1.2
@export var trail_burn_interval: float = 1.0  ## Each target gets a Burn stack this often.

var _dashing: bool = false
var _time: float = 0.0
var _direction: Vector3
var _start: Vector3
var _already_hit: Array[Node3D] = []


func _perform() -> void:
	var direction: Vector3 = fighter.input_direction()
	if direction == Vector3.ZERO:
		direction = fighter.aim_direction()
	_direction = direction.normalized()
	fighter.face(_direction)
	fighter.start_action(duration, &"dash", 1.0, true)  # The move drives movement.
	_start = fighter.global_position
	_time = 0.0
	_already_hit.clear()
	_dashing = true


func _physics_process(delta: float) -> void:
	if not _dashing:
		return
	_time += delta
	fighter.velocity = _direction * (distance / duration)
	fighter.move_and_slide()  # Walls and blocks still stop the dash.
	var chest: Vector3 = fighter.global_position + Vector3.UP * 1.0
	for target: Node3D in Melee.find_targets(fighter, chest, hit_radius, chest):
		if target in _already_hit:
			continue
		_already_hit.append(target)
		Hit.deliver(target, Hit.new(scaled(damage), fighter, _direction * knockback))
	if _time >= duration or fighter.is_knocked_out:
		_finish()


func _finish() -> void:
	_dashing = false
	fighter.end_action()
	fighter.velocity = _direction * fighter.move_speed  # Keep some momentum.
	var end: Vector3 = fighter.global_position
	var flat := Vector3(end.x - _start.x, 0.0, end.z - _start.z)
	if flat.length() < 0.3:
		return  # Blocked right away: no trail.
	Vfx.ground_strip(fighter, _start, end, trail_width, Vfx.FIRE, trail_lifetime)
	var box := BoxShape3D.new()
	box.size = Vector3(trail_width, 1.5, flat.length())
	var trail := DamageZone.create(fighter, box, (_start + end) * 0.5 + Vector3.UP * 0.75, fighter)
	trail.rotation.y = atan2(flat.x, flat.z)
	trail.damage_per_tick = 0.0
	trail.burn_stacks_per_tick = 1
	trail.tick_interval = trail_burn_interval
	trail.lifetime = trail_lifetime
	trail.is_burning_ground = true
	trail.melt_radius = flat.length() * 0.5
