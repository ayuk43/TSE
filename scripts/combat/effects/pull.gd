class_name Pull
extends StatusEffect
## Drags the target toward a point (Riptide Lash, later Vortex Pull). It moves
## the target directly, sliding along walls, and ends on arrival.

var point: Vector3
var speed: float = 18.0          ## m/s
var stop_distance: float = 0.3   ## Ends when this close to the point.


func _init(p_source: Node3D = null, p_point: Vector3 = Vector3.ZERO, p_speed: float = 18.0, p_max_time: float = 0.6) -> void:
	id = &"pull"
	source = p_source
	point = p_point
	speed = p_speed
	time_left = p_max_time


func merge(incoming: StatusEffect) -> void:
	var other := incoming as Pull
	point = other.point
	speed = other.speed
	time_left = other.time_left


func tick(target: Node, delta: float) -> void:
	time_left -= delta
	var body := target as CharacterBody3D
	if body == null:
		time_left = 0.0
		return
	var to_point: Vector3 = point - body.global_position
	to_point.y = 0.0
	var distance: float = to_point.length()
	if distance <= stop_distance:
		time_left = 0.0
		return
	body.velocity = Vector3(0.0, body.velocity.y, 0.0)
	body.move_and_collide(to_point / distance * minf(speed * delta, distance - stop_distance))


func label() -> String:
	return "Pulled"
