extends Move
## Nerissa's heavy (right click): a long water whip. The first enemy in front of
## her (up to 7 m) takes 26 damage and is pulled in close.

@export var damage: float = 26.0
@export var windup: float = 0.25
@export var recovery: float = 0.35
@export var reach: float = 7.0         ## Whip length (m).
@export var whip_width: float = 0.9    ## How wide the whip's hit area is.
@export var pull_to_distance: float = 1.6  ## Where the target ends up, in front of her (m).
@export var pull_speed: float = 18.0


func _perform() -> void:
	var aim: Vector3 = fighter.aim_direction()
	fighter.face(aim)
	fighter.start_action(windup + recovery, &"cast", 0.3)
	if not await wait(windup):
		return
	var chest: Vector3 = fighter.global_position + Vector3.UP * 1.2
	var target: Node3D = _first_target(aim)
	var end: Vector3 = chest + aim * reach
	if target:
		end = target.global_position + Vector3.UP * 1.2
		var hit := Hit.new(scaled(damage), fighter)
		hit.is_finisher = true
		hit.effects.append(Pull.new(fighter, fighter.global_position + aim * pull_to_distance, pull_speed))
		Hit.deliver(target, hit)
		Vfx.burst(fighter, end, 0.6, Vfx.WATER_LIGHT, 0.25)
	Vfx.beam(fighter, chest, end, 0.07, Vfx.WATER, 0.3)


## Nearest target along the whip (checked in steps from near to far).
func _first_target(aim: Vector3) -> Node3D:
	var chest: Vector3 = fighter.global_position + Vector3.UP * 1.0
	var step: float = 1.0
	while step <= reach:
		var found: Array[Node3D] = Melee.find_targets(fighter, chest + aim * step, whip_width, chest)
		if not found.is_empty():
			return found[0]
		step += 0.75
	return null
