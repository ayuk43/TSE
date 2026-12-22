class_name Projectile
extends Area3D
## A simple elemental projectile. It flies straight and disappears when it hits
## something or times out. On impact it damages what it hit, or, if
## explosion_radius > 0, everything nearby (Homura's Fireball). Enemy shields such
## as Blazing Guard stop it.

@export var speed: float = 26.0
@export var damage: float = 24.0
@export var lifetime: float = 2.0
## 0 = hit only the target touched. Above 0 = explode and hit everything in this radius.
@export var explosion_radius: float = 2.0
@export var explosion_push: float = 3.0  ## Knockback from the explosion (m/s).
## Knockback on a direct hit (m/s), used when there is no explosion.
@export var push: float = 0.0
## Spins the child named "Mesh" (radians per second), e.g. a rolling boulder.
@export var spin_speed: float = 0.0
@export var impact_color: Color = Color(1.0, 0.75, 0.3)

var direction: Vector3 = Vector3.FORWARD  # Set by whoever spawns the projectile.
var attacker: Node3D = null  # Set by whoever spawns it; gets the energy for hits.
## Returns fresh status effects for each target hit (e.g. func(): return [Slow.new(...)]).
var make_effects: Callable = Callable()
## Called with (target, hit) just before each hit is delivered, to change it.
var on_hit: Callable = Callable()
## Rock chunks fly out when it explodes (boulders).
var explosion_debris: bool = false
## Steers toward this target while it flies (Spirit Wisp). null = straight.
var homing_target: Node3D = null
var homing_turn: float = 4.0  ## How fast it turns (radians per second).
## Called once when it ends, hit or miss: on_end.call(position).
var on_end: Callable = Callable()

var _age: float = 0.0
var _has_hit: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	if is_instance_valid(homing_target):
		var want: Vector3 = (homing_target.global_position + Vector3.UP * 1.0 - global_position).normalized()
		direction = direction.slerp(want, clampf(homing_turn * delta, 0.0, 1.0)).normalized()
	global_position += direction * speed * delta
	if spin_speed != 0.0 and has_node("Mesh"):
		# Roll forward: spin around the axis pointing to the side of travel.
		var side: Vector3 = direction.cross(Vector3.UP).normalized()
		$Mesh.rotate(side, -spin_speed * delta)
	_age += delta
	if _age >= lifetime:
		_vanish()


func _on_body_entered(body: Node3D) -> void:
	if _has_hit or body == attacker:
		return  # Never hit the caster, and only hit once.
	_has_hit = true
	if explosion_radius > 0.0:
		_explode()
	else:
		Vfx.burst(self, global_position, 0.7, impact_color, 0.2)
		var hit := Hit.new(damage, attacker if is_instance_valid(attacker) else null, direction * push)
		_prepare(body, hit)
		Hit.deliver(body, hit)
	_vanish()


## Enemy shields (Water Shield, Blazing Guard) block the projectile; our own
## don't. An enemy Air Vortex sends it back at whoever threw it.
func _on_area_entered(area: Area3D) -> void:
	if _has_hit or not (area is DamageZone):
		return
	var zone := area as DamageZone
	if zone.owner_fighter == attacker:
		return
	if zone.deflects_projectiles:
		var back: Vector3 = direction * -1.0
		if is_instance_valid(attacker):
			back = (attacker.global_position + Vector3.UP * 1.0 - global_position).normalized()
		direction = back
		attacker = zone.owner_fighter  # Now it's theirs: it can hit the thrower.
		_age = 0.0
		Vfx.swirl(self, global_position, 0.8, Vfx.AIR, 0.3)
		return
	if not zone.blocks_projectiles:
		return
	_has_hit = true
	Vfx.burst(self, global_position, 0.6, impact_color, 0.2)
	_vanish()


## Removes the projectile, but lets the smoke and flames it left behind fade
## on their own instead of popping out of sight.
func _vanish() -> void:
	if on_end.is_valid():
		var ending: Callable = on_end
		on_end = Callable()
		ending.call(global_position)
	Vfx.leave_trails(self)
	queue_free()


func _explode() -> void:
	var center: Vector3 = global_position
	Vfx.burst(self, center, explosion_radius, impact_color)
	Vfx.flash(self, center, impact_color, 8.0, explosion_radius * 4.0, 0.3)
	Vfx.particles(self, center, impact_color, 36, explosion_radius * 3.0, 0.6, 4.0, 0.14)
	if explosion_debris:
		Vfx.debris(self, center, Vfx.EARTH, 10, 0.3, explosion_radius)  # Rock: chunks fly.
	if is_instance_valid(attacker) and "stats" in attacker and attacker.stats.element == CharacterLook.Element.FIRE:
		FrozenFloor.melt_in_sphere(self, center, explosion_radius)  # Fire melts ice.
	for target: Node3D in Melee.find_targets(self, center, explosion_radius, center):
		if target == attacker:
			continue
		var hit := Hit.new(damage, attacker if is_instance_valid(attacker) else null, Melee.push_away(center, target, explosion_push, 1.0, direction))
		_prepare(target, hit)
		Hit.deliver(target, hit)


func _prepare(target: Node, hit: Hit) -> void:
	if make_effects.is_valid():
		for effect: StatusEffect in make_effects.call():
			hit.effects.append(effect)
	if on_hit.is_valid():
		on_hit.call(target, hit)
