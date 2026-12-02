extends Move
## Nerissa's passive: when she hits a Soaked enemy, she heals 30% of the
## damage dealt. Always on; it has no key.

@export var heal_fraction: float = 0.3


func use() -> bool:
	return false  # Passives can't be pressed.


## Called by the Player for each of her hits that lands.
func on_owner_hit(target: Node, _hit: Hit, damage_dealt: float = 0.0) -> void:
	var effects: StatusEffects = target.get_node_or_null("StatusEffects") if is_instance_valid(target) else null
	if effects and effects.has(&"soaked") and damage_dealt > 0.0:
		fighter.heal(damage_dealt * heal_fraction)


func hud_status() -> String:
	return "Heals on Soaked"
