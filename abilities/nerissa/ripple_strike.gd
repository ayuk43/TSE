extends ComboAttack
## Nerissa's basic combo (left click): water-whip strikes, 9 / 9 / 15.
## The third hit leaves the target Soaked (15% slower for 3 s).

@export_group("Soaked (third hit)")
@export var soaked_duration: float = 3.0
@export var soaked_factor: float = 0.85  ## 0.85 = 15% slower.


func _add_to_hit(hit: Hit, index: int) -> void:
	if index == 2:
		hit.effects.append(Soaked.new(fighter, soaked_duration, soaked_factor))
