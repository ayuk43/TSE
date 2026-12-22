class_name TidalOrb
extends Projectile
## A water orb that bounces off walls and blocks (up to `bounces` times) and
## hits the first fighter or dummy it touches. Walls are handled with a ray
## ahead of the orb, so its own collision only looks for targets and shields.

@export var bounces: int = 3
@export var orb_radius: float = 0.4


func _physics_process(delta: float) -> void:
	var step: float = speed * delta
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(global_position, global_position + direction * (step + orb_radius), Melee.WALL_MASK)
	var result: Dictionary = space.intersect_ray(ray)
	if result.is_empty():
		global_position += direction * step
	elif bounces > 0:
		bounces -= 1
		var normal: Vector3 = result.normal
		direction = direction.bounce(normal)
		direction.y = 0.0
		direction = direction.normalized()
		global_position = (result.position as Vector3) + normal * orb_radius
		Vfx.burst(self, global_position, 0.5, Vfx.WATER_LIGHT, 0.15)
	else:
		Vfx.burst(self, global_position, 0.8, Vfx.WATER_LIGHT, 0.25)
		queue_free()
		return
	_age += delta
	if _age >= lifetime:
		queue_free()
