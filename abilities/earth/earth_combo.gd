extends ElementCombo
## Earth combos.
##   J  Rock Punches:   each punch hurls a rough chunk of stone; the last is a
##                      big rock that bursts on impact.
##   Z  Stone Stomps:   each stomp sends a line of jagged rock spikes ripping
##                      along the ground; the last stomp bursts a ring of
##                      spikes up all around you that launches everyone.
##   X  Rock Gauntlets: stone gathers on your fists; each punch smashes with
##                      flying rubble; the last one slams a boulder-fist into
##                      the enemy that knocks them far back and stuns.


func chain_names() -> Dictionary:
	return {&"basic_attack": "Rock Punches", &"combo_kicks": "Stone Stomps", &"combo_brawler": "Rock Gauntlets"}


func _element_hit(index: int) -> void:
	match chain():
		&"combo_kicks":
			_stomp(index)
		&"combo_brawler":
			_gauntlet(index)
		_:
			_rock_punch(index)


func _rock_punch(index: int) -> void:
	var b: EarthBalance = nums()
	var from: Vector3 = Bolt.muzzle(fighter, 0.5)
	var direction: Vector3 = Aim.direction(fighter, from, b.rock_range)
	var last: bool = index == 2
	Bolt.fire(fighter, from, direction, Bolt.Style.ROCK, 0.3 if last else 0.2, b.rock_speed, b.rock_range,
			hit_damage(index), knockback[index], 1.4 if last else 0.0)
	Vfx.debris(fighter, from, Vfx.EARTH, 3, 0.12, 0.6)
	if last:
		Player.shake_near(fighter, from, 0.06, 0.15, 6.0)


func _stomp(index: int) -> void:
	var aim: Vector3 = face_target(5.0)
	var feet: Vector3 = fighter.global_position
	Vfx.dust(fighter, feet, 0.8, 10)
	if index < 2:
		# A line of spikes rips along the ground toward the enemy.
		_spike_line(index, feet, aim)
	else:
		# A ring of spikes bursts up all around.
		for i in 12:
			var angle: float = TAU * i / 12.0
			var out := Vector3(sin(angle), 0.0, cos(angle))
			Vfx.rock_spike(fighter, feet + out * randf_range(1.3, 2.0), randf_range(1.1, 1.6), out, 0.5)
		Vfx.ground_circle(fighter, feet, 2.6, Vfx.EARTH, 0.4, 0.4)
		Player.shake_near(fighter, feet, 0.15, 0.3, 10.0)
		strike_around(index, feet + Vector3.UP * 0.8, 2.6, 7.0)


func _spike_line(index: int, from: Vector3, aim: Vector3) -> void:
	var already: Array[Node3D] = []
	for i in 5:
		var spot: Vector3 = from + aim * (1.2 + i * 0.8)
		Vfx.rock_spike(fighter, spot, 0.6 + i * 0.12, aim, 0.35)
		for target: Node3D in Melee.find_targets(fighter, spot + Vector3.UP * 0.7, 0.8, fighter.global_position + Vector3.UP):
			if target in already:
				continue
			already.append(target)
			var hit := Hit.new(hit_damage(index), fighter, Melee.push_away(fighter.global_position, target, knockback[index], 3.0, aim))
			Hit.deliver(target, hit)
		await fighter.get_tree().create_timer(0.04, false).timeout
		if not is_instance_valid(fighter):
			return


func _gauntlet(index: int) -> void:
	var aim: Vector3 = face_target(2.5)
	var fist: Vector3 = fighter.global_position + Vector3.UP * 1.25 + aim * 1.0
	if index < 2:
		# A stone fist: a chunk of rock forms and smashes.
		_fist_rock(fist, 0.35)
		Vfx.debris(fighter, fist, Vfx.EARTH_LIGHT, 4, 0.14, 1.0)
		Vfx.particles(fighter, fist, Vfx.DUST, 8, 2.5, 0.4, 2.0, 0.1, aim, 40.0)
		strike_front(index, aim, 1.2, 1.1, 0.0, Callable(), 1.15)
	else:
		# The boulder-fist: big hit, far knockback, short stun.
		_fist_rock(fist + aim * 0.3, 0.75)
		Vfx.debris(fighter, fist, Vfx.EARTH_LIGHT, 10, 0.22, 2.0)
		Vfx.dust(fighter, fist, 1.2, 14)
		Player.shake_near(fighter, fist, 0.15, 0.3, 10.0)
		strike_front(index, aim, 1.4, 1.4, 3.0, func() -> Array: return [Stun.new(fighter, 0.5)], 1.3)


## A rough rock that appears on the fist for a moment, then crumbles.
func _fist_rock(at: Vector3, size: float) -> void:
	var rock := RockShapes.rock(Vector3(size, size * 0.85, size * 1.1))
	fighter.get_tree().current_scene.add_child(rock)
	rock.global_position = at
	rock.scale *= 0.3
	var tween := rock.create_tween()
	tween.tween_property(rock, "scale", rock.scale / 0.3, 0.06)
	tween.tween_interval(0.12)
	tween.tween_callback(func() -> void: Vfx.debris(rock, rock.global_position, Vfx.EARTH_LIGHT, 4, size * 0.3, 1.2))
	tween.tween_callback(rock.queue_free)
