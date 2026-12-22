extends ElementCombo
## Air combos (the fastest of the four elements).
##   J  Air Blasts: quick blasts of air with light knockback.
##   Z  Wind Kicks: each kick throws a thin blade of air that flies far; the
##                  last is a spinning kick that whips up a whirlwind around
##                  you, lifting everyone close and throwing them out.
##   X  Gust Palms: open-palm strikes that blow enemies back; the last is an
##                  air cannon: a huge blast that launches them away.


func chain_names() -> Dictionary:
	return {&"basic_attack": "Air Blasts", &"combo_kicks": "Wind Kicks", &"combo_brawler": "Gust Palms"}


func _element_hit(index: int) -> void:
	match chain():
		&"combo_kicks":
			_wind_kick(index)
		&"combo_brawler":
			_gust_palm(index)
		_:
			_air_blast(index)


func _air_blast(index: int) -> void:
	var b: AirBalance = nums()
	var from: Vector3 = Bolt.muzzle(fighter, 0.45)
	var direction: Vector3 = Aim.direction(fighter, from, b.blast_range)
	Bolt.fire(fighter, from, direction, Bolt.Style.AIR, 0.3 if index == 2 else 0.22, b.blast_speed, b.blast_range,
			hit_damage(index), knockback[index])
	Vfx.swirl(fighter, from, 0.35, Vfx.AIR, 0.25, 0.15)


func _wind_kick(index: int) -> void:
	var b: AirBalance = nums()
	if index < 2:
		# A thin, wide blade of air off the kicking foot.
		var from: Vector3 = fighter.global_position + Vector3.UP * 0.9 + fighter.aim_direction() * 0.5
		var direction: Vector3 = Aim.direction(fighter, from, b.blast_range * 1.4)
		fighter.face(Vector3(direction.x, 0.0, direction.z).normalized())
		var blade := Bolt.fire(fighter, from, direction, Bolt.Style.AIR, 0.28, b.blast_speed * 1.1, b.blast_range * 1.4,
				hit_damage(index), knockback[index])
		var flip: float = 1.0 if fighter.combo.hit_number % 2 == 1 else -1.0
		var look := blade.get_node("Mesh") as Node3D
		look.scale = Vector3(3.2, 0.25, 0.9)  # Flat and wide: a crescent slice.
		look.rotation.z = 0.5 * flip
		Vfx.swirl(fighter, from, 0.6, Vfx.AIR, 0.25, 0.1)
	else:
		# Spinning kick: a whirlwind that lifts everyone close and flings them out.
		var center: Vector3 = fighter.global_position
		for i in 4:
			Vfx.swirl(fighter, center + Vector3.UP * (0.3 + i * 0.5), 2.4 - i * 0.3, Vfx.AIR, 0.5, 0.25)
		Vfx.wind_trails(fighter, 6, 1.8, Vfx.AIR, 0.6, Vector3.UP, 2.5)
		Vfx.particles(fighter, center + Vector3.UP * 0.2, Vfx.DUST, 20, 4.0, 0.6, 0.0, 0.12, Vector3.UP, 80.0)
		strike_around(index, center + Vector3.UP, 2.8, 6.0)


func _gust_palm(index: int) -> void:
	var aim: Vector3 = face_target(3.0)
	var palm: Vector3 = fighter.global_position + Vector3.UP * 1.2 + aim * 0.9
	if index < 2:
		# An open-palm strike: a puff of wind that blows them back.
		Vfx.swirl(fighter, palm, 0.45, Vfx.AIR, 0.25, 0.1)
		Vfx.particles(fighter, palm, Vfx.AIR, 12, 6.0, 0.3, 0.0, 0.08, aim, 25.0)
		strike_front(index, aim, 1.4, 1.3, 0.5, Callable(), 1.1)
	else:
		# Air cannon: rings of air blast forward and launch them away.
		for i in 4:
			Vfx.swirl(fighter, palm + aim * i * 0.9, 0.5 + i * 0.25, Vfx.AIR, 0.35, 0.1)
		Vfx.wind_trails(fighter, 5, 0.5, Vfx.AIR, 0.5, aim, 4.0)
		Vfx.particles(fighter, palm, Vfx.AIR, 30, 10.0, 0.4, 0.0, 0.1, aim, 20.0)
		Vfx.flash(fighter, palm, Vfx.AIR, 3.0, 6.0, 0.2)
		Player.shake_near(fighter, palm, 0.08, 0.2, 8.0)
		strike_front(index, aim, 2.2, 1.8, 5.0, Callable(), 1.3)
