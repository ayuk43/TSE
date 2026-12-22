class_name ElementCombo
extends ComboAttack
## The combo (J / Left mouse, and Z / X) for an elemental fighter. Damage,
## knockback and speed come from data/balance.tres; each element's script says
## what each hit does (a fire blast, a water whip, a stone chunk, an air blast).

@export var icon: StringName = &"fist"


func setup(owner_fighter: Player) -> void:
	var numbers: Resource = owner_fighter.element_balance()
	if numbers:
		damage = numbers.combo_damage
		knockback = numbers.combo_knockback
		combo_speed = numbers.combo_speed
	super(owner_fighter)


func nums() -> Resource:
	return fighter.element_balance()


func cooldown_fraction() -> float:
	return 0.0


## Damage for this hit (first / middle / last), with bonuses.
func hit_damage(index: int) -> float:
	return scaled(damage[index]) * _damage_scale()


func _on_hit_frame(index: int) -> void:
	if not is_instance_valid(fighter) or fighter.get_move(Slot.BASIC) != self:
		return  # Another fighter's combo was swapped in.
	_element_hit(index)


## Override: what each combo hit does (index 0 / 1 = normal, 2 = last hit).
## Check chain() to give the Z and X combos their own bending moves.
func _element_hit(index: int) -> void:
	super._on_hit_frame(index)


## Which combo is running: &"basic_attack" (J), &"combo_kicks" (Z) or
## &"combo_brawler" (X).
func chain() -> StringName:
	var current: ComboChain = fighter.combo.current_combo
	return current.input_action if current else &"basic_attack"


## Override: this element's names for the J, Z and X combos (HUD).
func chain_names() -> Dictionary:
	return {}


func hud_status() -> String:
	var combo: BasicCombo = fighter.combo
	if not combo.is_swinging():
		return "Ready"
	var title: String = chain_names().get(chain(), combo.current_combo.name)
	return "%s %d/%d" % [title, combo.hit_number, combo.combo_length()]


## Facing: toward the nearest enemy roughly in front (so close-range combo
## hits connect), else where you aim.
func face_target(max_range: float) -> Vector3:
	var aim: Vector3 = fighter.aim_direction()
	var target: Node3D = Aim.target_in_cone(fighter, aim, max_range, 40.0)
	if target:
		var to: Vector3 = target.global_position - fighter.global_position
		to.y = 0.0
		if to.length() > 0.05:
			aim = to.normalized()
	fighter.face(aim)
	return aim


## Hits everyone in a ball `reach` metres in front (chest height). `lift` adds
## upward knockback; `effects` are made fresh for each target by `make_effects`.
func strike_front(index: int, aim: Vector3, reach: float, radius: float, lift: float = 0.0,
		make_effects: Callable = Callable(), damage_factor: float = 1.0) -> Array[Node3D]:
	var hit_targets: Array[Node3D] = Melee.targets_in_front(fighter, aim, reach, radius)
	_strike(hit_targets, index, aim, lift, make_effects, damage_factor)
	return hit_targets


## Hits everyone within `radius` of `center`.
func strike_around(index: int, center: Vector3, radius: float, lift: float = 0.0,
		make_effects: Callable = Callable(), damage_factor: float = 1.0) -> Array[Node3D]:
	var hit_targets: Array[Node3D] = Melee.find_targets(fighter, center, radius, fighter.global_position + Vector3.UP)
	_strike(hit_targets, index, fighter.aim_direction(), lift, make_effects, damage_factor)
	return hit_targets


func _strike(hit_targets: Array[Node3D], index: int, aim: Vector3, lift: float, make_effects: Callable, damage_factor: float) -> void:
	for target: Node3D in hit_targets:
		var hit := Hit.new(hit_damage(index) * damage_factor, fighter, Melee.push_away(fighter.global_position, target, knockback[index], lift, aim))
		hit.is_finisher = index == 2
		hit.is_melee = true
		if make_effects.is_valid():
			for effect: StatusEffect in make_effects.call():
				hit.effects.append(effect)
		Hit.deliver(target, hit)
