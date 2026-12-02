extends Move
## Nerissa's Skill 2 (E): a line of ice spikes bursts from the floor and races
## forward. Each target it reaches takes 15 damage and is frozen for 1 s
## (1.5 s if Soaked). The floor along the line stays frozen (slippery) for 8 s.
## Walls and blocks stop it.

@export var damage: float = 15.0
@export var freeze_duration: float = 1.0
@export var soaked_freeze_duration: float = 1.5
@export var length: float = 10.0  ## m
@export var speed: float = 18.0   ## m/s
@export var hit_radius: float = 1.0
@export var spike_spacing: float = 0.9
@export_group("Frozen floor")
@export var floor_width: float = 2.0
@export var floor_lifetime: float = 8.0

var _active: bool = false
var _origin: Vector3
var _direction: Vector3
var _travelled: float = 0.0
var _next_spike: float = 0.0
var _already_hit: Array[Node3D] = []


func _perform() -> void:
	var aim: Vector3 = fighter.aim_direction()
	fighter.face(aim)
	fighter.start_action(0.35, &"slam", 0.3)
	_origin = fighter.global_position
	_direction = aim
	_travelled = 0.8
	_next_spike = _travelled
	_already_hit.clear()
	_active = true


func _physics_process(delta: float) -> void:
	if not _active:
		return
	var a: Vector3 = _origin + _direction * _travelled
	var b: Vector3 = a + _direction * minf(speed * delta, length - _travelled)
	var space := fighter.get_world_3d().direct_space_state
	var blocked: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3.UP * 0.4, b + Vector3.UP * 0.4, Melee.WALL_MASK, [fighter.get_rid()]))
	if not blocked.is_empty():
		b = Vector3((blocked.position as Vector3).x, a.y, (blocked.position as Vector3).z) - _direction * 0.1
		_active = false
	_travelled += a.distance_to(b)
	while _next_spike <= _travelled:
		Vfx.ice_spike(fighter, _origin + _direction * _next_spike + Vector3(randf_range(-0.25, 0.25), 0.0, randf_range(-0.25, 0.25)))
		_next_spike += spike_spacing
	DamageZone.extinguish_in_sphere(fighter, b, 1.5)  # Ice and water put out fire.
	var center: Vector3 = b + Vector3.UP * 1.0
	for target: Node3D in Melee.find_targets(fighter, center, hit_radius, center):
		if target in _already_hit:
			continue
		_already_hit.append(target)
		var effects: StatusEffects = target.get_node_or_null("StatusEffects")
		var soaked: bool = effects != null and effects.has(&"soaked")
		var hit := Hit.new(scaled(damage), fighter)
		hit.effects.append(Freeze.new(fighter, soaked_freeze_duration if soaked else freeze_duration))
		Hit.deliver(target, hit)
	if _travelled >= length - 0.01:
		_active = false
	if not _active:
		FrozenFloor.create_strip(fighter, _origin + _direction * 0.8, _origin + _direction * _travelled, floor_width, floor_lifetime)
