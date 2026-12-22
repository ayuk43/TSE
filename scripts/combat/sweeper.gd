class_name Sweeper
extends Node3D
## Something that travels along the ground and hits each target it touches once
## (Water's freezing wave, Air's tornado). Stops at walls. Add visuals as
## children; they move with it.

var owner_fighter: Node3D = null
var direction: Vector3 = Vector3.FORWARD
var speed: float = 10.0
var lifetime: float = 1.0
var radius: float = 1.5
## Called once per target touched: on_touch.call(target).
var on_touch: Callable = Callable()
## Called once when it ends (time up or hit a wall).
var on_end: Callable = Callable()

var _age: float = 0.0
var _touched: Array[Node3D] = []


static func create(fighter: Node3D, start: Vector3, p_direction: Vector3, p_speed: float, p_lifetime: float, p_radius: float) -> Sweeper:
	var sweeper := Sweeper.new()
	sweeper.owner_fighter = fighter
	sweeper.direction = Vector3(p_direction.x, 0.0, p_direction.z).normalized()
	sweeper.speed = p_speed
	sweeper.lifetime = p_lifetime
	sweeper.radius = p_radius
	fighter.get_tree().current_scene.add_child(sweeper)
	sweeper.global_position = start
	sweeper.rotation.y = atan2(sweeper.direction.x, sweeper.direction.z)
	return sweeper


func _physics_process(delta: float) -> void:
	_age += delta
	var step: Vector3 = direction * speed * delta
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var chest: Vector3 = global_position + Vector3.UP * 0.8
	var wall: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(chest, chest + step + direction * 0.4, Melee.WALL_MASK))
	if not wall.is_empty() or _age >= lifetime:
		_end()
		return
	global_position += step
	if not is_instance_valid(owner_fighter):
		return
	for target: Node3D in Melee.find_targets(owner_fighter as CollisionObject3D, chest, radius, chest):
		if target in _touched or target == owner_fighter:
			continue
		_touched.append(target)
		if on_touch.is_valid():
			on_touch.call(target)


func _end() -> void:
	if on_end.is_valid():
		on_end.call()
	set_physics_process(false)
	queue_free()
