extends Move
## Gorran's heavy (right click): a slow overhead smash in front of him. The
## ground shock deals 30 damage around the impact and breaks breakable cover
## blocks there (the low clay blocks; they rebuild after 10 s).

@export var damage: float = 30.0
@export var windup: float = 0.45     ## Seconds before the smash lands.
@export var recovery: float = 0.4
@export var impact_distance: float = 1.8  ## How far in front it lands (m).
@export var shock_radius: float = 2.2
@export var knockback: float = 4.0
@export var launch: float = 2.0
@export var breaks_blocks: bool = true


func _perform() -> void:
	var aim: Vector3 = fighter.aim_direction()
	fighter.face(aim)
	fighter.start_action(windup + recovery, &"slam", 0.15)
	if not await wait(windup):
		return
	var spot: Vector3 = fighter.global_position + aim * impact_distance
	Vfx.ground_circle(fighter, spot, shock_radius, Vfx.EARTH, 0.35, 0.55)
	Vfx.burst(fighter, spot + Vector3.UP * 0.3, 1.0, Vfx.EARTH_LIGHT, 0.25)
	Vfx.debris(fighter, spot, Vfx.EARTH, 8, 0.25, 2.0)
	var chest: Vector3 = fighter.global_position + Vector3.UP * 1.0
	for target: Node3D in Melee.find_targets(fighter, spot + Vector3.UP * 1.0, shock_radius, chest):
		var hit := Hit.new(scaled(damage), fighter, Melee.push_away(spot, target, knockback, launch, aim))
		hit.is_finisher = true
		Hit.deliver(target, hit)
	if breaks_blocks:
		for block: BreakableBlock in BreakableBlock.find_in_sphere(fighter, spot + Vector3.UP * 0.6, shock_radius):
			block.break_block()
