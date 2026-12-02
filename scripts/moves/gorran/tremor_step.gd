extends Move
## Gorran's movement ability (Shift): a short, heavy leap (in the direction you
## move, or where you aim if standing still). Landing deals 5 damage nearby and
## slows enemies by 40% for 1.5 s.

@export var damage: float = 5.0
@export var distance: float = 5.0     ## m
@export var leap_time: float = 0.5
@export var leap_height: float = 1.6
@export var radius: float = 3.0       ## Landing shock size.
@export var slow_duration: float = 1.5
@export var slow_factor: float = 0.6  ## 0.6 = 40% slower.

var _leap: Leap = null


func _perform() -> void:
	var direction: Vector3 = fighter.input_direction()
	if direction == Vector3.ZERO:
		direction = fighter.aim_direction()
	direction = direction.normalized()
	fighter.face(direction)
	# A low hop: cover blocks stop it short instead of being jumped through.
	var target: Vector3 = Leap.landing_point(fighter, direction, distance, false)
	_leap = Leap.new(fighter.global_position, target, leap_height, leap_time)
	fighter.start_action(leap_time + 0.15, &"dive", 0.0, true)


func _physics_process(delta: float) -> void:
	if _leap and _leap.step(fighter, delta):
		var spot: Vector3 = _leap.to
		_leap = null
		_land(spot)


func _land(spot: Vector3) -> void:
	Vfx.ground_circle(fighter, spot, radius, Vfx.EARTH, 0.4, 0.5)
	Vfx.debris(fighter, spot, Vfx.EARTH, 8, 0.22, radius * 0.8)
	var center: Vector3 = spot + Vector3.UP * 1.0
	for target: Node3D in Melee.find_targets(fighter, center, radius, center):
		var hit := Hit.new(scaled(damage), fighter)
		hit.effects.append(Slow.new(fighter, slow_duration, slow_factor))
		Hit.deliver(target, hit)
