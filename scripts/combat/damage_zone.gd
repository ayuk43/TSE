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

## Turn on to send enemy projectiles back at their thrower (Air Vortex).
var deflects_projectiles: bool = false:
	set(value):
		deflects_projectiles = value
		collision_layer = SHIELD_LAYER if value or blocks_projectiles else 0

## Fire zones (Blazing Guard, Flame Jet trail) melt frozen floor this close.
var melt_radius: float = 0.0
## Burning ground can be put out by water (DamageZone.extinguish_in_sphere).
var is_burning_ground: bool = false
## Made by an elemental reaction (Magma): its hits can't start another one.
var from_reaction: bool = false
## Gives each hit these status effects: make_effects.call() -> Array.
var make_effects: Callable = Callable()
## Copied onto every hit (e.g. &"lava").
var tag: StringName = &""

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


## Water puts out burning ground whose centre is inside this sphere.
static func extinguish_in_sphere(near: Node, center: Vector3, radius: float) -> void:
	for node: Node in near.get_tree().get_nodes_in_group(&"burning_ground"):
		var zone := node as DamageZone
		if zone and not zone.is_queued_for_deletion() and zone.global_position.distance_to(center) <= radius:
			Vfx.burst(zone, zone.global_position, 0.8, Color(0.9, 0.9, 0.9), 0.4)  # A puff of steam.
			if zone.tag == &"lava":
				# Water turns lava into harmless cooled rock.
				var crust := RockShapes.rock(Vector3(1.6, 0.25, 1.6), VfxLook.rock_material(Color(0.28, 0.24, 0.22)))
				zone.get_tree().current_scene.add_child(crust)
				crust.global_position = zone.global_position + Vector3.DOWN * 0.7
				crust.get_tree().create_timer(4.0, false).timeout.connect(crust.queue_free)
			zone.queue_free()


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	if is_burning_ground and not is_in_group(&"burning_ground"):
		add_to_group(&"burning_ground")
	if melt_radius > 0.0:
		FrozenFloor.melt_in_sphere(self, global_position, melt_radius)
	for body: Node3D in get_overlapping_bodies():
		if body == owner_fighter or not body.has_method("receive_hit"):
			continue
		if body.has_method("ignores_zone") and body.ignores_zone(self):
			continue
		if _age - _last_hit.get(body, -INF) < tick_interval - 0.001:
			continue
		_last_hit[body] = _age
		var hit := Hit.new(damage_per_tick, owner_fighter if is_instance_valid(owner_fighter) else null)
		if burn_stacks_per_tick > 0:
			var burn := Burn.new(owner_fighter if is_instance_valid(owner_fighter) else null)
			burn.stacks = burn_stacks_per_tick
			hit.effects.append(burn)
		if damage_per_tick <= 0.0:
			hit.is_damage_over_time = true  # Effect only: no flinch.
		hit.is_reaction = from_reaction
		hit.tag = tag
		if make_effects.is_valid():
			for effect: StatusEffect in make_effects.call():
				hit.effects.append(effect)
		Hit.deliver(body, hit)
