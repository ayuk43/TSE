extends Move
## Homura's heavy (right click): a wide burning swing for 34 damage. Targets with
## at least 3 Burn stacks take double damage.

@export var damage: float = 34.0
@export var burn_stacks_for_bonus: int = 3
@export var bonus_multiplier: float = 2.0
@export var windup: float = 0.3     ## Seconds before the swing lands.
@export var recovery: float = 0.35  ## Seconds after it lands before you can act.
@export var reach: float = 1.3
@export var radius: float = 1.7     ## Wide: catches targets beside you too.
@export var knockback: float = 5.0


func _perform() -> void:
	var aim: Vector3 = fighter.aim_direction()
	fighter.face(aim)
	fighter.start_action(windup + recovery, &"cleave", 0.25)
	if not await wait(windup):
		return
	var chest: Vector3 = fighter.global_position + Vector3.UP * 1.0
	Vfx.burst(fighter, chest + aim * reach, radius * 0.6, Vfx.FIRE_LIGHT, 0.2)
	Vfx.ground_circle(fighter, fighter.global_position + aim * reach, radius, Vfx.FIRE, 0.25)
	for target: Node3D in Melee.targets_in_front(fighter, aim, reach, radius):
		var amount: float = damage
		var effects: StatusEffects = target.get_node_or_null("StatusEffects")
		if effects and effects.stacks(&"burn") >= burn_stacks_for_bonus:
			amount *= bonus_multiplier
		var hit := Hit.new(scaled(amount), fighter, Melee.push_away(fighter.global_position, target, knockback, 0.0, aim))
		hit.is_finisher = true
		Hit.deliver(target, hit)
