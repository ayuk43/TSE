class_name Melee
## Shared close-range hit check. Every melee move (combo hits, kicks, smashes)
## can use strike() instead of writing its own collision code.

const TARGET_MASK: int = 2 | 4  ## Physics layers "Player" and "Targets".
const WALL_MASK: int = 1        ## Physics layer "World".


## Hits every target inside a sphere `reach` metres in front of the attacker
## (at chest height), once each. Never hits the attacker, and never hits through
## walls or blocks. Returns the total damage dealt.
static func strike(attacker: CharacterBody3D, aim: Vector3, reach: float, radius: float,
		damage: float, knockback: float, is_finisher: bool = false) -> float:
	var space: PhysicsDirectSpaceState3D = attacker.get_world_3d().direct_space_state
	var chest: Vector3 = attacker.global_position + Vector3.UP * 1.0

	var sphere := SphereShape3D.new()
	sphere.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, chest + aim * reach)
	query.collision_mask = TARGET_MASK
	query.exclude = [attacker.get_rid()]

	var total: float = 0.0
	var already_hit: Array[Node] = []
	for result: Dictionary in space.intersect_shape(query, 16):
		var target: Node3D = result.collider as Node3D
		if target == null or target == attacker or target in already_hit:
			continue
		already_hit.append(target)
		# Is there a wall or block between us? Then the swing can't reach it.
		var ray := PhysicsRayQueryParameters3D.create(chest, target.global_position + Vector3.UP * 1.0, WALL_MASK)
		if not space.intersect_ray(ray).is_empty():
			continue
		# Push the target straight away from the attacker.
		var away: Vector3 = target.global_position - attacker.global_position
		away.y = 0.0
		away = away.normalized() if away.length() > 0.01 else aim
		var hit := Hit.new(damage, attacker, away * knockback)
		hit.is_finisher = is_finisher
		total += Hit.deliver(target, hit)
	return total
