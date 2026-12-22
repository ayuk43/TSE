class_name Melee
## Shared "who is in this area?" checks for melee swings, explosions and
## eruptions. Moves call these to find targets, then build and deliver their
## own Hit for each one.

## Physics layers "Player", "Targets" and "Terrain" (ice walls and other
## created objects that attacks can break).
const TARGET_MASK: int = 2 | 4 | 16
const WALL_MASK: int = 1        ## Physics layer "World".


## Everything that can be hit inside a sphere, except `exclude_body`, and except
## targets hidden behind a wall or block as seen from `line_from`.
## Set `through_walls` for attacks that come up out of the ground (no line of sight needed).
static func find_targets(exclude_body: CollisionObject3D, center: Vector3, radius: float, line_from: Vector3, through_walls: bool = false) -> Array[Node3D]:
	var space: PhysicsDirectSpaceState3D = exclude_body.get_world_3d().direct_space_state
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, center)
	query.collision_mask = TARGET_MASK
	query.exclude = [exclude_body.get_rid()]

	var found: Array[Node3D] = []
	for result: Dictionary in space.intersect_shape(query, 32):
		var target: Node3D = result.collider as Node3D
		if target == null or target == exclude_body or target in found or not target.has_method("receive_hit"):
			continue
		if through_walls:
			found.append(target)
			continue
		var ray := PhysicsRayQueryParameters3D.create(line_from, target.global_position + Vector3.UP * 1.0, WALL_MASK)
		var blocker: Dictionary = space.intersect_ray(ray)
		if not blocker.is_empty() and blocker.collider != target:
			continue  # A wall or block is in the way (terrain can be hit itself).
		found.append(target)
	return found


## Targets in a sphere `reach` metres in front of the attacker at chest height.
static func targets_in_front(attacker: CharacterBody3D, aim: Vector3, reach: float, radius: float) -> Array[Node3D]:
	var chest: Vector3 = attacker.global_position + Vector3.UP * 1.0
	return find_targets(attacker, chest + aim * reach, radius, chest)


## Knockback pushing `target` straight away from `from` (flat), plus `lift` upward.
static func push_away(from: Vector3, target: Node3D, strength: float, lift: float = 0.0, fallback: Vector3 = Vector3.FORWARD) -> Vector3:
	var away: Vector3 = target.global_position - from
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else fallback
	return away * strength + Vector3.UP * lift
