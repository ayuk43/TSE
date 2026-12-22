extends EnvoyMove
## Vesper Crimsontide, the Puppeteer (Water branch: blood control). A dark
## controller who seizes the enemy's body and moves it against their will.
## Techniques: marionette_yank, pressure_pulse, puppet_hold, pain_mirror,
## shadow_drift, puppet_master, iron_grip (passive).

const BLOOD := Color(0.75, 0.04, 0.1)

var _mirror_left: float = 0.0
var _mirror_fx: Node3D = null
var _puppet: Node3D = null
var _puppet_left: float = 0.0
var _puppet_tick: float = 0.0
var _puppet_strings: float = 0.0


## Control effects last longer on hurt enemies (passive Iron Grip).
func _hold_time(target: Node3D, seconds: float) -> float:
	var grip: Move = fighter.get_move(Slot.PASSIVE)
	if grip is EnvoyMove and (grip as EnvoyMove).technique == &"iron_grip" and health_fraction(target) < 0.5:
		return seconds * (1.0 + (grip as EnvoyMove).amount)
	return seconds


func _grip_stacks(target: Node3D) -> int:
	if target.get("status_effects"):
		return (target.status_effects as StatusEffects).stacks(&"grip")
	return 0


## Red threads from her hand to the target.
func _threads(target: Node3D, seconds: float = 0.25) -> void:
	for i in 3:
		var offset := Vector3(randf_range(-0.2, 0.2), randf_range(-0.3, 0.4), 0.0)
		Vfx.beam(fighter, hand(0.4) + offset * 0.3, chest_of(target) + offset, 0.015, BLOOD, seconds)


## F  Marionette Yank: jerks the enemy toward you and flips them on their back.
func t_marionette_yank() -> void:
	aim()
	cast(0.45, 0.1)
	var target: Node3D = target_ahead(reach, 30.0)
	if target == null:
		return
	_threads(target, 0.4)
	var front: Vector3 = fighter.global_position + fighter.aim_direction() * 1.3
	strike(target, damage, Vector3.UP * 4.0, [Pull.new(fighter, front, 22.0, 0.5), Stun.new(fighter, _hold_time(target, 0.6))], true)
	Vfx.particles(fighter, chest_of(target), BLOOD, 18, 3.0, 0.4, -4.0, 0.06)


## E  Pressure Pulse: a short pulse (Reach m) that slows (Amount = speed left)
## for Duration s.
func t_pressure_pulse() -> void:
	var direction: Vector3 = aim()
	cast(0.35, 0.3)
	var center: Vector3 = chest_of(fighter) + direction * reach * 0.5
	Vfx.burst(fighter, center, reach * 0.5, BLOOD, 0.3)
	Vfx.swirl(fighter, fighter.global_position + direction * reach * 0.5, reach * 0.5, BLOOD, 0.3, 1.0)
	for target: Node3D in strike_cone(reach, 50.0, damage, 3.0):
		if target.get("status_effects"):
			(target.status_effects as StatusEffects).apply(Slow.new(fighter, _hold_time(target, duration), amount))


## C  Puppet Hold: freezes the enemy in place for Duration s (Amount s with
## 3 Grip stacks from the combo).
func t_puppet_hold() -> void:
	aim()
	cast(0.4, 0.2)
	var target: Node3D = target_ahead(reach, 30.0)
	if target == null:
		return
	var seconds: float = amount if _grip_stacks(target) >= 3 else duration
	_threads(target, seconds)
	if target.get("status_effects"):
		(target.status_effects as StatusEffects).remove(&"grip")
	strike(target, damage, Vector3.ZERO, [Stun.new(fighter, _hold_time(target, seconds))])
	Vfx.burst(fighter, chest_of(target), 0.9, BLOOD, 0.3)


## Q  Pain Mirror: for Duration s, Amount of the damage you take (0.3 = 30%)
## is sent back to the attacker.
func t_pain_mirror() -> void:
	cast(0.3, 0.6)
	_mirror_left = duration
	if is_instance_valid(_mirror_fx):
		_mirror_fx.queue_free()
	_mirror_fx = Node3D.new()
	fighter.add_child(_mirror_fx)
	_mirror_fx.position = Vector3.UP * 1.0
	var shell := glow_ball(_mirror_fx, BLOOD, 1.0, 1.2)
	(shell.material_override as StandardMaterial3D).albedo_color = Color(BLOOD, 0.2)


func on_owner_hurt(hit: Hit, taken: float) -> void:
	if technique != &"pain_mirror" or _mirror_left <= 0.0 or hit.is_secondary:
		return
	var attacker: Node3D = hit.attacker
	if not is_instance_valid(attacker) or attacker == fighter:
		return
	var back := Hit.new(taken * amount, fighter)
	back.is_secondary = true  # Can't bounce back again.
	back.is_reaction = true
	Hit.deliver(attacker, back)
	Vfx.beam(fighter, chest_of(fighter), chest_of(attacker), 0.03, BLOOD, 0.2)


## Shift  Shadow Drift: a low, gliding dash (Reach m) that leaves a red mist.
func t_shadow_drift() -> void:
	var direction: Vector3 = dash(reach, 0.3)
	for i in 4:
		Vfx.smoke(fighter, fighter.global_position + Vector3.UP * 0.4 - direction * i * 0.6, Color(0.5, 0.03, 0.06), 4, 1.2, 0.3, 1.2)
		if not await wait(0.07):
			return


## R  Puppet Master: you control the enemy's body for Duration s: walk them
## (your movement keys) into walls, lava or ice. They can't attack.
## Damage is dealt over the hold.
func t_puppet_master() -> void:
	aim()
	var target: Node3D = target_ahead(reach, 35.0)
	if target == null or not target.get("status_effects"):
		return
	cast(duration, 0.0)
	_puppet = target
	_puppet_left = duration
	_puppet_tick = 0.0
	strike(target, 0.01, Vector3.ZERO, [Puppeted.new(fighter, duration)])
	Vfx.burst(fighter, chest_of(target), 1.2, BLOOD, 0.4)


func _tick(delta: float) -> void:
	match technique:
		&"pain_mirror":
			if _mirror_left > 0.0:
				_mirror_left -= delta
				if _mirror_left <= 0.0 and is_instance_valid(_mirror_fx):
					_mirror_fx.queue_free()
		&"puppet_master":
			if _puppet_left > 0.0:
				_run_puppet(delta)


func _run_puppet(delta: float) -> void:
	_puppet_left -= delta
	var held: bool = is_instance_valid(_puppet) and (_puppet.status_effects as StatusEffects).has(&"puppeted")
	if not held or fighter.is_knocked_out:
		_puppet_left = 0.0
		fighter.end_action()
		return
	var steer: Vector3 = fighter.input_direction()
	if steer == Vector3.ZERO and fighter.controller:
		steer = fighter.aim_direction()  # Bots push you away from them.
	var body := _puppet as CharacterBody3D
	if body and steer != Vector3.ZERO:
		body.move_and_collide(steer * 4.5 * delta)
	_puppet_strings -= delta
	if _puppet_strings <= 0.0:
		_puppet_strings = 0.2
		_threads(_puppet, 0.22)
	_puppet_tick += delta
	if _puppet_tick >= 0.5:
		_puppet_tick -= 0.5
		var hit := Hit.new(scaled(damage) * 0.5 / maxf(duration, 0.5), fighter)
		hit.is_damage_over_time = true
		Hit.deliver(_puppet, hit)


## Passive Iron Grip: your control effects last Amount longer (0.25 = 25%) on
## enemies below half health. (Used by _hold_time above.)
func t_iron_grip() -> void:
	pass
