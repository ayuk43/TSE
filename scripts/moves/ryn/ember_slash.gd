extends Move
## Ryn's basic combo (left click): three fiery strikes, 11 / 11 / 20 damage.
## Every hit adds one Burn stack (2 damage per second per stack for 3 s, up to 5).
## Timing (windup, chain window) is on the fighter's BasicCombo node.

@export var damage: Array[float] = [11.0, 11.0, 20.0]
@export var knockback: Array[float] = [0.8, 0.8, 3.0]  ## m/s
@export var reach: float = 1.1   ## How far in front the hit area sits (m).
@export var radius: float = 0.9  ## Size of the hit area (m).

@export_group("Burn")
@export var burn_damage_per_second: float = 2.0  ## Per stack.
@export var burn_duration: float = 3.0
@export var burn_max_stacks: int = 5


func setup(owner_fighter: Player) -> void:
	super(owner_fighter)
	fighter.combo.hit_frame.connect(_on_hit_frame)


## The combo can be clicked again mid-swing (that queues the next hit), so it
## only checks for *other* actions, not for its own swing.
func can_use() -> bool:
	return not fighter.is_doing_action() and not fighter.is_knocked_out


func use() -> bool:
	if not can_use():
		return false
	fighter.combo.press()
	return true


func make_burn() -> Burn:
	return Burn.new(fighter, burn_damage_per_second, burn_duration, burn_max_stacks)


func hud_status() -> String:
	var combo: BasicCombo = fighter.combo
	return "Hit %d/3" % ((combo.current_index if combo.is_swinging() else combo.next_index) + 1)


func _on_hit_frame(index: int) -> void:
	var aim: Vector3 = fighter.aim_direction()
	for target: Node3D in Melee.targets_in_front(fighter, aim, reach, radius):
		var hit := Hit.new(scaled(damage[index]), fighter, Melee.push_away(fighter.global_position, target, knockback[index], 0.0, aim))
		hit.is_finisher = index == 2
		hit.effects.append(make_burn())
		Hit.deliver(target, hit)
