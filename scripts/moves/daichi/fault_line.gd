extends Move
## Daichi's Skill 2 (E): a crack races forward along the floor. Each target it
## reaches takes 15 damage and is stunned for 1 s. Walls and blocks stop it.

@export var damage: float = 15.0
@export var stun_duration: float = 1.0
@export var length: float = 10.0  ## How far the crack travels (m).
@export var speed: float = 16.0   ## m/s
@export var hit_radius: float = 1.0
@export var crack_width: float = 0.55
@export var crack_color: Color = Color(0.32, 0.2, 0.1)  ## Dark, to stand out on the yellow floor.

var _active: bool = false
var _origin: Vector3
var _direction: Vector3
var _travelled: float = 0.0
var _already_hit: Array[Node3D] = []


func _perform() -> void:
	var aim: Vector3 = fighter.aim_direction()
	fighter.face(aim)
	fighter.start_action(0.35, &"slam", 0.3)
	_origin = fighter.global_position
	_direction = aim
	_travelled = 0.6
	_already_hit.clear()
	_active = true


func _physics_process(delta: float) -> void:
	if not _active:
		return
	var a: Vector3 = _origin + _direction * _travelled
	var b: Vector3 = a + _direction * minf(speed * delta, length - _travelled)
	# Walls and blocks stop the crack (checked at knee height).
	var space := fighter.get_world_3d().direct_space_state
	var blocked: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3.UP * 0.4, b + Vector3.UP * 0.4, Melee.WALL_MASK, [fighter.get_rid()]))
	if not blocked.is_empty():
		b = Vector3((blocked.position as Vector3).x, a.y, (blocked.position as Vector3).z) - _direction * 0.1
		_active = false
	Vfx.ground_strip(fighter, a, b, crack_width, crack_color, 1.5)
	_travelled += a.distance_to(b)
	var center: Vector3 = b + Vector3.UP * 1.0
	for target: Node3D in Melee.find_targets(fighter, center, hit_radius, center):
		if target in _already_hit:
			continue
		_already_hit.append(target)
		var hit := Hit.new(scaled(damage), fighter)
		hit.effects.append(Stun.new(fighter, stun_duration))
		Hit.deliver(target, hit)
		Vfx.debris(fighter, target.global_position, Vfx.EARTH, 5, 0.2, 1.0)
	if _travelled >= length - 0.01:
		_active = false
