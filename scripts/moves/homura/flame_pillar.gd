extends Move
## Homura's Skill 2 (E): marks the ground in front of her; after 0.5 s a pillar of
## fire erupts there, dealing 28 damage and launching targets into the air.

@export var damage: float = 28.0
@export var delay: float = 0.5      ## Warning time before the eruption.
@export var distance: float = 6.0   ## How far ahead the pillar appears (stops at walls).
@export var radius: float = 1.8
@export var launch: float = 8.0     ## Upward speed given to targets (m/s).
@export var push: float = 1.5


func _perform() -> void:
	var aim: Vector3 = fighter.aim_direction()
	fighter.face(aim)
	fighter.start_action(0.4, &"slam", 0.2)
	var spot: Vector3 = target_point(aim)
	Vfx.ground_circle(fighter, spot, radius, Vfx.FIRE, delay)
	if not await wait(delay):
		return
	Vfx.column(fighter, spot, radius, 4.0)
	FrozenFloor.melt_in_sphere(fighter, spot, radius)
	var center: Vector3 = spot + Vector3.UP * 1.0
	for target: Node3D in Melee.find_targets(fighter, center, radius, center):
		var hit := Hit.new(scaled(damage), fighter, Melee.push_away(spot, target, push, launch, aim))
		hit.is_finisher = true
		Hit.deliver(target, hit)


## `distance` metres ahead on the floor, or just in front of a wall if one is closer.
func target_point(aim: Vector3) -> Vector3:
	var from: Vector3 = fighter.global_position + Vector3.UP * 1.0
	var to: Vector3 = from + aim * distance
	var ray := PhysicsRayQueryParameters3D.create(from, to, Melee.WALL_MASK, [fighter.get_rid()])
	var result: Dictionary = fighter.get_world_3d().direct_space_state.intersect_ray(ray)
	if not result.is_empty():
		to = (result.position as Vector3) - aim * 0.6
	return Vector3(to.x, fighter.global_position.y, to.z)
