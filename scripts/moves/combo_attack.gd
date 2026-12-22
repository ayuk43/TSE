class_name ComboAttack
extends Move
## The fighter's basic combos (left click = Fists, Z = Kicks, X = Brawler).
## Every fighter's basic attack uses this: set the damage, knockback and reach
## on the move node. A fighter with an extra twist (e.g. Homura's Burn) extends
## this script and overrides _add_to_hit().
## Which hits each combo has, and their timing, is in data/combos.tres.

## Damage of the first hit, the middle hits, and the last hit (finisher).
## Each hit's Damage Scale in data/combos.tres multiplies these.
@export var damage: Array[float] = [10.0, 10.0, 18.0]
## Knockback of the first, middle and last hit (m/s).
@export var knockback: Array[float] = [1.0, 1.0, 6.0]
@export var reach: float = 1.1   ## How far in front the hit area sits (m).
@export var radius: float = 0.9  ## Size of the hit area (m).
## Combo speed (1 = normal, 1.4 = 40% faster swings).
@export var combo_speed: float = 1.0
## Colour of a small splash where each hit lands (fully transparent = none).
@export var impact_color: Color = Color(1, 1, 1, 0)


func setup(owner_fighter: Player) -> void:
	super(owner_fighter)
	fighter.combo.speed = combo_speed
	fighter.combo.hit_frame.connect(_on_hit_frame)


## The combo can be clicked again mid-swing (that queues the next hit), so it
## only checks for *other* actions, not for its own swing.
func can_use() -> bool:
	return not fighter.is_doing_action() and not fighter.is_blocking and fighter.can_act()


func use() -> bool:
	return use_combo(&"basic_attack")


## Starts or continues the combo on this button (basic_attack, combo_kicks...).
func use_combo(action: StringName) -> bool:
	# Forward lunge, back launcher, aerial chain, dive kick (shared by everyone).
	if fighter.actions and fighter.actions.try_attack(action):
		return true
	if not can_use():
		return false
	fighter.combo.press_action(action)
	return true


func hud_status() -> String:
	var combo: BasicCombo = fighter.combo
	if not combo.is_swinging():
		return "Ready"
	return "%s %d/%d" % [combo.current_combo.name, combo.hit_number, combo.combo_length()]


## The current hit's Damage Scale from data/combos.tres.
func _damage_scale() -> float:
	var current: ComboHit = fighter.combo.current_hit
	return current.damage_scale if current else 1.0


## Override to add effects to each hit (index 0, 1 or 2).
func _add_to_hit(_hit: Hit, _index: int) -> void:
	pass


func _on_hit_frame(index: int) -> void:
	if not is_instance_valid(fighter) or fighter.get_move(Slot.BASIC) != self:
		return  # Another fighter's combo was swapped in.
	var aim: Vector3 = fighter.aim_direction()
	for target: Node3D in Melee.targets_in_front(fighter, aim, reach, radius):
		var hit := Hit.new(scaled(damage[index]) * _damage_scale(), fighter, Melee.push_away(fighter.global_position, target, knockback[index], 0.0, aim))
		hit.is_finisher = index == 2
		hit.is_melee = true
		_add_to_hit(hit, index)
		Hit.deliver(target, hit)
		if impact_color.a > 0.0:
			Vfx.burst(fighter, target.global_position + Vector3.UP * 1.2, 0.5 if index < 2 else 0.8, impact_color, 0.2)
