extends ComboAttack
## Homura's basic combo (left click): three fiery strikes, 11 / 11 / 20 damage.
## Every hit adds one Burn stack (2 damage per second per stack for 3 s, up to 5).

@export_group("Burn")
@export var burn_damage_per_second: float = 2.0  ## Per stack.
@export var burn_duration: float = 3.0
@export var burn_max_stacks: int = 5


func _add_to_hit(hit: Hit, _index: int) -> void:
	hit.effects.append(Burn.new(fighter, burn_damage_per_second, burn_duration, burn_max_stacks))
