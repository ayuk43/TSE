class_name Hit
extends RefCounted
## Everything one attack carries to its target. Attacks build a Hit and hand it
## to Hit.deliver(); the target decides what it does with it (receive_hit).

var damage: float = 0.0
var attacker: Node3D = null       ## Who dealt it. null = no one (tests, training key).
var knockback: Vector3 = Vector3.ZERO  ## Velocity pushed onto the target (m/s). Positive y launches.
var is_finisher: bool = false     ## A big hit (shown with a larger number).
var is_damage_over_time: bool = false  ## A Burn tick etc. (no flinch or push).
var effects: Array[StatusEffect] = []  ## Status effects to apply (a fresh one per target).
## Follow-up damage (e.g. Titan rock eruptions). Doesn't trigger "on hit" effects again.
var is_secondary: bool = false
## Element of the attack (CharacterLook.Element), or -1 for none. Filled in from
## the attacker automatically. Fire melts ice; water washes off Burn.
var element: int = -1


func _init(p_damage: float = 0.0, p_attacker: Node3D = null, p_knockback: Vector3 = Vector3.ZERO) -> void:
	damage = p_damage
	attacker = p_attacker
	knockback = p_knockback


## Sends the hit to a target and tells the attacker how much landed (for energy
## and "on hit" effects). Returns the damage actually dealt (0 if ignored).
static func deliver(target: Node, hit: Hit) -> float:
	if target == null or target == hit.attacker or not target.has_method("receive_hit"):
		return 0.0
	if hit.element < 0 and is_instance_valid(hit.attacker) and "stats" in hit.attacker and hit.attacker.stats:
		hit.element = hit.attacker.stats.element
	var dealt: float = target.receive_hit(hit)
	if dealt > 0.0 and is_instance_valid(hit.attacker) and hit.attacker.has_method("on_hit_landed"):
		hit.attacker.on_hit_landed(dealt, target, hit)
	return dealt
