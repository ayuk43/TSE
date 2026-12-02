class_name DamageZone
extends Area3D
## An invisible area that hurts whatever stands in it, every `tick_interval`
## seconds, for `lifetime` seconds. Used for Blazing Guard's ring and Flash
## Step's fire trail; later moves (whirlpools, lava) can reuse it.
## Can also block enemy projectiles (Blazing Guard).

const SHIELD_LAYER: int = 8  ## Physics layer 4 "Shields" (projectiles check it).

var owner_fighter: Node3D = null    ## Never hurts this fighter; its projectiles pass through.
var damage_per_tick: float = 0.0
var tick_interval: float = 0.5
var lifetime: float = 1.0
var burn_stacks_per_tick: int = 0   ## Adds Burn to targets each tick (0 = none).
## Turn on to stop enemy projectiles (they check the "Shields" physics layer).
var blocks_projectiles: bool = false:
	set(value):
		blocks_projectiles = value
		collision_layer = SHIELD_LAYER if value else 0

var _age: float = 0.0
var _last_hit: Dictionary = {}  # target -> time of its last tick


## Creates a zone with the given shape at `world_position` (or as a child of
## `follow`, so it moves with it). Set the damage fields on the returned zone.
static func create(near: Node, shape: Shape3D, world_position: Vector3, owner_body: Node3D, follow: Node3D = null) -> DamageZone:
	var zone := DamageZone.new()
	zone.owner_fighter = owner_body
	zone.collision_layer = 0
	zone.collision_mask = Melee.TARGET_MASK
	var collision := CollisionShape3D.new()
	collision.shape = shape
	zone.add_child(collision)
	if follow:
		follow.add_child(zone)
		zone.position = world_position
	else:
		near.get_tree().current_scene.add_child(zone)
		zone.global_position = world_position
	return zone


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	for body: Node3D in get_overlapping_bodies():
		if body == owner_fighter or not body.has_method("receive_hit"):
			continue
		if _age - _last_hit.get(body, -INF) < tick_interval - 0.001:
			continue
		_last_hit[body] = _age
		var hit := Hit.new(damage_per_tick, owner_fighter)
		if burn_stacks_per_tick > 0:
			var burn := Burn.new(owner_fighter)
			burn.stacks = burn_stacks_per_tick
			hit.effects.append(burn)
		if damage_per_tick <= 0.0:
			hit.is_damage_over_time = true  # Effect only: no flinch.
		Hit.deliver(body, hit)
