class_name Projectile
extends Area3D
## A simple elemental projectile. It flies straight and disappears when it hits
## something or times out. On impact it damages what it hit, or, if
## explosion_radius > 0, everything nearby (Ryn's Fireball). Enemy shields such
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

var _age: float = 0.0
var _has_hit: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	if spin_speed != 0.0 and has_node("Mesh"):
		# Roll forward: spin around the axis pointing to the side of travel.
		var side: Vector3 = direction.cross(Vector3.UP).normalized()
		$Mesh.rotate(side, -spin_speed * delta)
	_age += delta
	if _age >= lifetime:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if _has_hit or body == attacker:
		return  # Never hit the caster, and only hit once.
	_has_hit = true
	if explosion_radius > 0.0:
		_explode()
	else:
		Vfx.burst(self, global_position, 0.7, impact_color, 0.2)
		Hit.deliver(body, Hit.new(damage, attacker, direction * push))
	queue_free()


## Enemy shields (e.g. Blazing Guard) block the projectile; our own don't.
func _on_area_entered(area: Area3D) -> void:
	if _has_hit or not (area is DamageZone) or not (area as DamageZone).blocks_projectiles:
		return
	if (area as DamageZone).owner_fighter == attacker:
		return
	_has_hit = true
	Vfx.burst(self, global_position, 0.6, impact_color, 0.2)
	queue_free()


func _explode() -> void:
	var center: Vector3 = global_position
	Vfx.burst(self, center, explosion_radius)
	if is_instance_valid(attacker) and "stats" in attacker and attacker.stats.element == CharacterLook.Element.FIRE:
		FrozenFloor.melt_in_sphere(self, center, explosion_radius)  # Fire melts ice.
	for target: Node3D in Melee.find_targets(self, center, explosion_radius, center):
		if target == attacker:
			continue
		var hit := Hit.new(damage, attacker, Melee.push_away(center, target, explosion_push, 1.0, direction))
		Hit.deliver(target, hit)
