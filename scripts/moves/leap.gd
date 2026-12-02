class_name Leap
extends RefCounted
## Carries a fighter along an arc from one spot to another (Phoenix Rebirth,
## Tremor Step). The path itself ignores collisions, so choose the landing spot
## with landing_point(): it stops short of the room walls and never lands
## inside a block.

var from: Vector3
var to: Vector3
var height: float
var duration: float
var time: float = 0.0


func _init(p_from: Vector3, p_to: Vector3, p_height: float, p_duration: float) -> void:
	from = p_from
	to = p_to
	height = p_height
	duration = maxf(p_duration, 0.01)


## Moves the fighter one physics frame along the arc. Returns true on landing.
func step(fighter: CharacterBody3D, delta: float) -> bool:
	time += delta
	var k: float = clampf(time / duration, 0.0, 1.0)
	var spot: Vector3 = from.lerp(to, k)
	spot.y += height * 4.0 * k * (1.0 - k)  # A simple arc.
	fighter.global_position = spot
	fighter.velocity = Vector3.ZERO
	return k >= 1.0


## Up to `max_distance` along `direction`, short of walls, and moved back
## toward the fighter if it would be inside a cover block or a target.
## over_cover = true: a high leap that passes over cover (only the room walls
## stop it). false: a low hop that also stops in front of cover blocks.
static func landing_point(fighter: CharacterBody3D, direction: Vector3, max_distance: float, over_cover: bool = true) -> Vector3:
	# A high leap is checked 3 m up (above every cover block, max 2.6 m);
	# a low hop at chest height, so blocks stop it.
	var from: Vector3 = fighter.global_position + Vector3.UP * (3.0 if over_cover else 1.0)
	var to: Vector3 = from + direction * max_distance
	var space := fighter.get_world_3d().direct_space_state
	var result: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, Melee.WALL_MASK, [fighter.get_rid()]))
	if not result.is_empty():
		to = (result.position as Vector3) - direction * 0.6
	var spot := Vector3(to.x, fighter.global_position.y, to.z)
	var steps: int = ceili(spot.distance_to(fighter.global_position) / 0.5)
	for i in steps:
		if fits(fighter, spot):
			return spot
		spot -= direction * 0.5
	return fighter.global_position


## True if a fighter-sized capsule fits at `spot` without touching a block or target.
static func fits(fighter: CharacterBody3D, spot: Vector3) -> bool:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform = Transform3D(Basis.IDENTITY, spot + Vector3.UP * 0.95)
	query.collision_mask = Melee.WALL_MASK | 4
	query.exclude = [fighter.get_rid()]
	return fighter.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()
