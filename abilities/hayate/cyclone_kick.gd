extends Move
## Hayate's heavy (right click): a spinning kick that hits everyone around her
## for 24 and launches them into the air.

@export var damage: float = 24.0
@export var windup: float = 0.2
@export var recovery: float = 0.3
@export var radius: float = 1.9   ## Hits all around her.
@export var launch: float = 9.0   ## Upward speed given to targets (m/s).
@export var push: float = 2.0


func _perform() -> void:
	fighter.start_action(windup + recovery, &"spin", 0.4)
	if not await wait(windup):
		return
	var center: Vector3 = fighter.global_position + Vector3.UP * 1.0
	Vfx.ground_circle(fighter, fighter.global_position, radius, Vfx.AIR, 0.3, 0.5)
	Vfx.burst(fighter, center, radius * 0.7, Vfx.AIR, 0.25)
	for target: Node3D in Melee.find_targets(fighter, center, radius, center):
		var hit := Hit.new(scaled(damage), fighter, Melee.push_away(fighter.global_position, target, push, launch, fighter.aim_direction()))
		hit.is_finisher = true
		Hit.deliver(target, hit)
