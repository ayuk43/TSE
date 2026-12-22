extends ElementCombo
## Fire combos.
##   J  Fire Blasts:   every hit throws a fire blast; the last one explodes.
##   Z  Flame Kicks:   each kick sweeps an arc of fire in front of you; the last
##                     is a spinning kick that throws a ring of fire all around.
##   X  Blazing Fists: close punches that burst into flame and set the enemy
##                     burning; the last is a rising uppercut inside a pillar
##                     of fire that launches them.


func chain_names() -> Dictionary:
	return {&"basic_attack": "Fire Blasts", &"combo_kicks": "Flame Kicks", &"combo_brawler": "Blazing Fists"}


func _element_hit(index: int) -> void:
	match chain():
		&"combo_kicks":
			_flame_kick(index)
		&"combo_brawler":
			_blazing_fist(index)
		_:
			_fire_blast(index)


func _fire_blast(index: int) -> void:
	var b: FireBalance = nums()
	var from: Vector3 = Bolt.muzzle(fighter, 0.45)
	var direction: Vector3 = Aim.direction(fighter, from, b.blast_range)
	var last: bool = index == 2
	Bolt.fire(fighter, from, direction, Bolt.Style.FIRE, 0.32 if last else 0.2, b.blast_speed, b.blast_range,
			hit_damage(index), knockback[index], 1.3 if last else 0.0)
	Vfx.particles(fighter, from, Vfx.FIRE_LIGHT, 10, 3.0, 0.25, -2.0, 0.07, direction, 25.0)
	Vfx.flash(fighter, from, Vfx.FIRE, 3.0, 5.0, 0.12)


func _flame_kick(index: int) -> void:
	var aim: Vector3 = face_target(3.5)
	var chest: Vector3 = fighter.global_position + Vector3.UP * 0.9
	if index < 2:
		# A sweeping arc of flame from the kicking foot.
		var flip: float = 1.0 if fighter.combo.hit_number % 2 == 1 else -1.0
		for i in 9:
			var angle: float = deg_to_rad(lerpf(-70.0, 70.0, i / 8.0)) * flip
			var point: Vector3 = chest + aim.rotated(Vector3.UP, angle) * 2.0 + Vector3.UP * (i / 8.0 - 0.5) * 0.5 * flip
			Vfx.particles(fighter, point, Vfx.FIRE, 5, 2.0, 0.35, -2.0, 0.12, aim.rotated(Vector3.UP, angle), 30.0)
		Vfx.flash(fighter, chest + aim * 1.5, Vfx.FIRE, 3.0, 5.0, 0.15)
		strike_front(index, aim, 1.7, 1.5, 0.0, func() -> Array: return [_burn(1.5)])
	else:
		# Spinning kick: a ring of fire rolls out all around.
		var center: Vector3 = fighter.global_position
		for i in 16:
			var angle: float = TAU * i / 16.0
			var out := Vector3(sin(angle), 0.0, cos(angle))
			Vfx.particles(fighter, center + out * 1.2 + Vector3.UP * 0.6, Vfx.FIRE, 8, 5.0, 0.4, -1.5, 0.14, out, 20.0)
		Vfx.ground_circle(fighter, center, 3.0, Vfx.FIRE, 0.45, 0.4)
		Vfx.flames(fighter, center + aim * 1.5, Vector3(0.8, 1.0, 0.8), 0.6)
		Vfx.flash(fighter, center + Vector3.UP, Vfx.FIRE, 6.0, 8.0, 0.25)
		Player.shake_near(fighter, center, 0.08, 0.2, 8.0)
		strike_around(index, center + Vector3.UP, 3.0, 2.5, func() -> Array: return [_burn(2.5)])


func _blazing_fist(index: int) -> void:
	var aim: Vector3 = face_target(2.5)
	var fist: Vector3 = fighter.global_position + Vector3.UP * 1.25 + aim * 1.0
	if index < 2:
		# Each punch bursts into flame at the fist.
		Vfx.burst(fighter, fist, 0.55, Vfx.FIRE, 0.2)
		Vfx.particles(fighter, fist, Vfx.FIRE_LIGHT, 12, 4.0, 0.25, -1.0, 0.08, aim, 35.0)
		strike_front(index, aim, 1.2, 1.1, 0.0, func() -> Array: return [_burn(2.0)], 1.1)
	else:
		# Rising uppercut inside a pillar of fire.
		var spot: Vector3 = fighter.global_position + aim * 1.3
		Vfx.column(fighter, spot, 0.8, 4.0, Vfx.FIRE, 0.6)
		Vfx.flames(fighter, spot, Vector3(1.0, 2.2, 1.0), 0.7)
		Vfx.burst(fighter, fist + Vector3.UP * 0.4, 0.9, Vfx.FIRE, 0.3)
		Vfx.flash(fighter, fist, Vfx.FIRE, 7.0, 8.0, 0.3)
		Player.shake_near(fighter, spot, 0.1, 0.25, 8.0)
		strike_front(index, aim, 1.3, 1.3, 9.0, func() -> Array: return [_burn(3.0)], 1.3)


## A short burn (2 damage a second).
func _burn(seconds: float) -> StatusEffect:
	return Burn.new(fighter, 2.0, seconds)
