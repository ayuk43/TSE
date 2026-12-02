extends Move
## Ryn's ultimate (F, costs 100 energy): leaps toward where you aim and crashes
## down in an explosion (70 damage, launches targets). For 5 s after landing,
## if Ryn would be knocked out she revives once with 25% health instead.

@export var damage: float = 70.0
@export var max_distance: float = 10.0  ## Leap range (stops before walls).
@export var leap_time: float = 0.7
@export var leap_height: float = 4.0    ## Clears every cover block.
@export var radius: float = 3.5         ## Explosion size.
@export var launch: float = 6.0
@export var push: float = 6.0
@export_group("Rebirth")
@export var revive_window: float = 5.0
@export var revive_health_fraction: float = 0.25

var _leaping: bool = false
var _time: float = 0.0
var _from: Vector3
var _to: Vector3
var _revive_left: float = 0.0


func _perform() -> void:
	var aim: Vector3 = fighter.aim_direction()
	fighter.face(aim)
	_from = fighter.global_position
	_to = landing_point(aim)
	fighter.start_action(leap_time + 0.25, &"dive", 0.0, true)  # The move drives movement.
	_time = 0.0
	_leaping = true


func is_revive_ready() -> bool:
	return _revive_left > 0.0


## Called by the Player when its health hits 0. Returns true if Ryn revived.
func try_prevent_death() -> bool:
	if _revive_left <= 0.0:
		return false
	_revive_left = 0.0
	fighter.health.revive_to(fighter.health.max_health * revive_health_fraction)
	Vfx.burst(fighter, fighter.global_position + Vector3.UP * 1.0, 2.5, Vfx.FIRE_LIGHT, 0.6)
	Vfx.column(fighter, fighter.global_position, 1.2, 3.5, Vfx.FIRE_LIGHT, 0.8)
	return true


func hud_status() -> String:
	if _revive_left > 0.0:
		return "Rebirth %.1fs" % _revive_left
	return super()


func _physics_process(delta: float) -> void:
	_revive_left = maxf(_revive_left - delta, 0.0)
	if not _leaping:
		return
	_time += delta
	var k: float = clampf(_time / leap_time, 0.0, 1.0)
	var position: Vector3 = _from.lerp(_to, k)
	position.y += leap_height * 4.0 * k * (1.0 - k)  # A simple arc.
	fighter.global_position = position
	fighter.velocity = Vector3.ZERO
	if k >= 1.0:
		_land()


func _land() -> void:
	_leaping = false
	# A compact blast plus a ground ring showing the full damage area (a huge
	# see-through ball would cover the whole screen from the camera).
	Vfx.burst(fighter, _to + Vector3.UP * 0.8, 1.6, Vfx.FIRE, 0.45)
	Vfx.column(fighter, _to, 1.0, 3.0, Vfx.FIRE_LIGHT, 0.5)
	Vfx.ground_circle(fighter, _to, radius, Vfx.FIRE, 0.6, 0.6)
	var center: Vector3 = _to + Vector3.UP * 1.0
	for target: Node3D in Melee.find_targets(fighter, center, radius, center):
		var hit := Hit.new(scaled(damage), fighter, Melee.push_away(_to, target, push, launch, fighter.aim_direction()))
		hit.is_finisher = true
		Hit.deliver(target, hit)
	_revive_left = revive_window


## Where the leap lands: up to max_distance ahead, short of the room walls, and
## moved back toward Ryn if it would be inside a cover block.
func landing_point(aim: Vector3) -> Vector3:
	# Check the path 3 m up: above every cover block (max 2.6 m), so only the
	# room walls (8 m) limit the leap. Ryn dives over cover.
	var from: Vector3 = fighter.global_position + Vector3.UP * 3.0
	var to: Vector3 = from + aim * max_distance
	var space := fighter.get_world_3d().direct_space_state
	var result: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, Melee.WALL_MASK, [fighter.get_rid()]))
	if not result.is_empty():
		to = (result.position as Vector3) - aim * 0.6
	var spot := Vector3(to.x, fighter.global_position.y, to.z)
	var steps: int = ceili(spot.distance_to(fighter.global_position) / 0.5)
	for i in steps:
		if _fits(spot):
			return spot
		spot -= aim * 0.5
	return fighter.global_position


func _fits(spot: Vector3) -> bool:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform = Transform3D(Basis.IDENTITY, spot + Vector3.UP * 0.95)
	query.collision_mask = Melee.WALL_MASK | 4
	query.exclude = [fighter.get_rid()]
	return fighter.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()
