class_name ComboAttack
extends Move
## A basic three-hit combo (left click). Every fighter's basic attack uses this:
## set the damage, knockback and reach on the move node. A fighter with an
## extra twist (e.g. Ryn's Burn) extends this script and overrides _add_to_hit().
## Timing (windup, chain window) is on the fighter's BasicCombo node.

@export var damage: Array[float] = [10.0, 10.0, 18.0]
@export var knockback: Array[float] = [1.0, 1.0, 6.0]  ## m/s
@export var reach: float = 1.1   ## How far in front the hit area sits (m).
@export var radius: float = 0.9  ## Size of the hit area (m).
## Colour of a small splash where each hit lands (fully transparent = none).
@export var impact_color: Color = Color(1, 1, 1, 0)


func setup(owner_fighter: Player) -> void:
	super(owner_fighter)
	fighter.combo.hit_frame.connect(_on_hit_frame)


## The combo can be clicked again mid-swing (that queues the next hit), so it
## only checks for *other* actions, not for its own swing.
func can_use() -> bool:
	return not fighter.is_doing_action() and not fighter.is_blocking and fighter.can_act()


func use() -> bool:
	if not can_use():
		return false
	fighter.combo.press()
	return true


func hud_status() -> String:
	var combo: BasicCombo = fighter.combo
	return "Hit %d/3" % ((combo.current_index if combo.is_swinging() else combo.next_index) + 1)


## Override to add effects to each hit (index 0, 1 or 2).
func _add_to_hit(_hit: Hit, _index: int) -> void:
	pass


func _on_hit_frame(index: int) -> void:
	if not is_instance_valid(fighter) or fighter.get_move(Slot.BASIC) != self:
		return  # Another fighter's combo was swapped in.
	var aim: Vector3 = fighter.aim_direction()
	for target: Node3D in Melee.targets_in_front(fighter, aim, reach, radius):
		var hit := Hit.new(scaled(damage[index]), fighter, Melee.push_away(fighter.global_position, target, knockback[index], 0.0, aim))
		hit.is_finisher = index == 2
		_add_to_hit(hit, index)
		Hit.deliver(target, hit)
		if impact_color.a > 0.0:
			Vfx.burst(fighter, target.global_position + Vector3.UP * 1.2, 0.5 if index < 2 else 0.8, impact_color, 0.2)
