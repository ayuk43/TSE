class_name EnvoyCombo
extends ElementCombo
## The combo (J, Z and X) for the sub-element envoys. All three buttons do the
## envoy's own strikes; `style` picks which (spark, blast, sky, spirit, pulse,
## vein, vine, iron, molten, sand). Damage, push and reach are on the node:
## open the envoy's kit scene and click its combo.

@export var style: StringName = &"spark"
## Damage of the first hit, the middle hits, and the last hit.
@export var combo_damage: Array[float] = [9.0, 9.0, 15.0]
## Push of the first, middle and last hit (m/s).
@export var combo_push: Array[float] = [1.0, 1.0, 5.0]
@export var combo_reach: float = 1.4
@export var combo_radius: float = 1.1


## Extra number for the style's special effect (e.g. Shizuku's 4th-hit heal).
var combo_amount: float = 0.0


func setup(owner_fighter: Player) -> void:
	super(owner_fighter)
	var envoy: EnvoyTuning = owner_fighter.envoy_tuning()
	if envoy:  # Numbers from data/combat_tuning.tres.
		combo_damage = [envoy.basic_damage, envoy.basic_damage, envoy.basic_finisher]
		combo_push = [envoy.basic_push, envoy.basic_push, envoy.finisher_push]
		combo_reach = envoy.basic_reach
		combo_amount = envoy.basic_amount
	damage = combo_damage.duplicate()
	knockback = combo_push.duplicate()


func _element_hit(index: int) -> void:
	var giant: bool = fighter.get_meta(&"colossus", false)  # Thorne's Swamp Colossus.
	var reach_now: float = combo_reach * (2.0 if giant else 1.0)
	var aim: Vector3 = face_target(reach_now + 2.0)
	var fist: Vector3 = fighter.global_position + Vector3.UP * 1.2 + aim * minf(reach_now, 1.4)
	var last: bool = index == 2
	var factor: float = 1.5 if giant else 1.0
	match style:
		&"spark":  # Zarek: electric jabs; the last one stuns.
			Vfx.zap(fighter, fighter.global_position + Vector3.UP * 1.25 + aim * 0.4, fist + aim * 0.5, Vfx.LIGHTNING, 0.04, 0.12, 2)
			Vfx.flash(fighter, fist, Vfx.LIGHTNING, 3.0, 4.0, 0.1)
			_hit(index, aim, reach_now, func(t: Node3D) -> Array:
				var effects: Array = [Stun.new(fighter, 0.3)] if last else []
				return effects + EnvoyMove.overcharge(fighter, t), factor)
		&"blast":  # Dax: tiny explosions; the last blows you both apart.
			Vfx.burst(fighter, fist, 0.45 if not last else 0.9, Vfx.FIRE, 0.18)
			Vfx.particles(fighter, fist, Vfx.FIRE_LIGHT, 10, 4.0, 0.25, -1.0, 0.07, aim, 40.0)
			_hit(index, aim, reach_now, Callable(), factor)
			if last:
				fighter.velocity = -aim * 9.0 + Vector3.UP * 2.0
		&"sky":  # Soren: palm strikes of air, on the ground or in the air.
			Vfx.swirl(fighter, fist, 0.5, Vfx.AIR, 0.2, 0.2)
			Vfx.particles(fighter, fist, Vfx.AIR, 10, 4.0, 0.25, 0.0, 0.08, aim, 30.0)
			_hit(index, aim, reach_now, Callable(), factor)
		&"spirit":  # Lumi: glowing palms; the last marks the enemy.
			Vfx.burst(fighter, fist, 0.5, Color(0.72, 0.6, 1.0), 0.2)
			Vfx.particles(fighter, fist, Color(0.8, 0.7, 1.0), 12, 3.0, 0.4, 0.5, 0.08)
			_hit(index, aim, reach_now, func(_t: Node3D) -> Array:
				return [Mark.new(fighter, &"spirit_mark", "Spirit Mark", 3.0)] if last else [], factor)
		&"pulse":  # Shizuku: water palms; the last heals her 5%.
			Vfx.sheet(fighter, fist, Vfx.FLIPBOOKS + "splash_white.png", Vector2i(4, 4), 1.0 if not last else 1.8, 0.35, Color(0.6, 1.0, 0.95))
			var hit_any: bool = _hit(index, aim, reach_now, Callable(), factor)
			if last and hit_any:
				fighter.heal(fighter.health.max_health * (combo_amount if combo_amount > 0.0 else 0.05))
		&"vein":  # Vesper: each hit tightens her grip (up to 3 stacks).
			Vfx.particles(fighter, fist, Color(0.7, 0.04, 0.08), 14, 3.0, 0.4, -3.0, 0.07)
			Vfx.burst(fighter, fist, 0.4, Color(0.6, 0.05, 0.1), 0.15)
			_hit(index, aim, reach_now, func(_t: Node3D) -> Array:
				return [Mark.new(fighter, &"grip", "Grip", 6.0, 3)], factor)
		&"vine":  # Thorne: long vine lashes; the last wraps and pulls.
			Vfx.beam(fighter, fighter.global_position + Vector3.UP * 1.2, fighter.global_position + Vector3.UP * 1.0 + aim * reach_now * 1.3, 0.06, Color(0.3, 0.55, 0.18), 0.2)
			_hit(index, aim, reach_now, func(_t: Node3D) -> Array:
				return [Pull.new(fighter, fighter.global_position + aim * 1.3, 10.0, 0.4)] if last else [], factor)
		&"iron":  # Kova: metal-plated punches; the last stuns.
			Vfx.particles(fighter, fist, Color(1.0, 0.85, 0.5), 10, 6.0, 0.2, -6.0, 0.04, aim, 50.0)
			Vfx.flash(fighter, fist, Color(1.0, 0.9, 0.7), 2.0, 3.0, 0.08)
			_hit(index, aim, reach_now, func(_t: Node3D) -> Array:
				return [Stun.new(fighter, 0.3)] if last else [], factor)
		&"molten":  # Oruk: glowing-hot punches; the last sets them burning.
			Vfx.burst(fighter, fist, 0.5 if not last else 0.9, Color(1.0, 0.4, 0.1), 0.2)
			Vfx.particles(fighter, fist, Color(1.0, 0.45, 0.1), 10, 3.0, 0.5, -6.0, 0.08)
			_hit(index, aim, reach_now, func(_t: Node3D) -> Array:
				return [Burn.new(fighter, 2.0, 3.0)] if last else [], factor)
		&"sand":  # Zahid: sand whips; the last throws sand in their eyes.
			Vfx.beam(fighter, fighter.global_position + Vector3.UP * 1.2, fist + aim * 0.8, 0.08, Vfx.DUST, 0.2)
			Vfx.dust(fighter, fist + Vector3.DOWN * 0.8, 0.8, 10)
			_hit(index, aim, reach_now, func(_t: Node3D) -> Array:
				return [Blind.new(fighter, 0.5, Color(0.85, 0.72, 0.5), 0.85)] if last else [], factor)
		_:
			_hit(index, aim, reach_now, Callable(), factor)


## Hits whoever is in front. make_effects.call(target) -> Array of effects.
## Returns true if anyone was hit.
func _hit(index: int, aim: Vector3, reach_now: float, make_effects: Callable, factor: float) -> bool:
	var hit_list: Array[Node3D] = Melee.targets_in_front(fighter, aim, reach_now, combo_radius)
	for target: Node3D in hit_list:
		var hit := Hit.new(hit_damage(index) * factor, fighter, Melee.push_away(fighter.global_position, target, knockback[index], 0.0, aim))
		hit.is_finisher = index == 2
		hit.is_melee = true
		if make_effects.is_valid():
			for effect: StatusEffect in make_effects.call(target):
				hit.effects.append(effect)
		Hit.deliver(target, hit)
	return not hit_list.is_empty()
