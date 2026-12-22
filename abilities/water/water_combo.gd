extends ElementCombo
## Water combos.
##   J  Water Whips: water whips that reach a few metres; the last one soaks.
##   Z  Tide Kicks:  each kick flings a crescent of water that splashes and
##                   slows; the last is a spinning kick that sends a ring-wave
##                   of water rolling outward, pushing everyone back.
##   X  Ice Fists:   your fists freeze into ice; each punch chips ice shards
##                   (slows); the last one drives ice spikes up out of the
##                   ground under the enemy and freezes them for a moment.


func chain_names() -> Dictionary:
	return {&"basic_attack": "Water Whips", &"combo_kicks": "Tide Kicks", &"combo_brawler": "Ice Fists"}


func _element_hit(index: int) -> void:
	match chain():
		&"combo_kicks":
			_tide_kick(index)
		&"combo_brawler":
			_ice_fist(index)
		_:
			_water_whip(index)


func _water_whip(index: int) -> void:
	var b: WaterBalance = nums()
	var aim: Vector3 = face_target(b.whip_reach + 0.8)
	var hand: Vector3 = fighter.global_position + Vector3.UP * 1.3 + aim * 0.3
	var tip: Vector3 = fighter.global_position + Vector3.UP * 1.0 + aim * b.whip_reach
	# A curved whip: out and slightly up, then down onto the target.
	var side: Vector3 = aim.cross(Vector3.UP) * (0.5 if index % 2 == 0 else -0.5)
	var middle: Vector3 = hand.lerp(tip, 0.5) + Vector3.UP * 0.35 + side
	Vfx.beam(fighter, hand, middle, 0.1, Vfx.WATER, 0.25)
	Vfx.beam(fighter, middle, tip, 0.08, Vfx.WATER_LIGHT, 0.25)
	Vfx.particles(fighter, tip, Vfx.WATER_LIGHT, 14, 3.0, 0.45, 6.0, 0.07)
	var chest: Vector3 = fighter.global_position + Vector3.UP * 1.0
	strike_around(index, chest + aim * b.whip_reach * 0.6, b.whip_reach * 0.55, 0.0,
			func() -> Array: return [Soaked.new(fighter, b.soaked_time, b.soaked_factor)] if index == 2 else [])


func _tide_kick(index: int) -> void:
	var b: WaterBalance = nums()
	var aim: Vector3 = face_target(3.5)
	var chest: Vector3 = fighter.global_position + Vector3.UP * 0.8
	if index < 2:
		# A crescent of water flung off the kicking foot.
		var flip: float = 1.0 if fighter.combo.hit_number % 2 == 1 else -1.0
		var last_point: Vector3 = chest
		for i in 7:
			var angle: float = deg_to_rad(lerpf(-60.0, 60.0, i / 6.0)) * flip
			var point: Vector3 = chest + aim.rotated(Vector3.UP, angle) * 2.1 + Vector3.UP * (0.35 - absf(i / 6.0 - 0.5))
			if i > 0:
				Vfx.beam(fighter, last_point, point, 0.09, Vfx.WATER, 0.22)
			last_point = point
		Vfx.particles(fighter, chest + aim * 2.0, Vfx.WATER_LIGHT, 16, 3.5, 0.45, 8.0, 0.07, aim, 50.0)
		strike_front(index, aim, 1.8, 1.5, 0.0, func() -> Array: return [Slow.new(fighter, 1.0, 0.8)])
	else:
		# Spinning kick: a ring-wave of water rolls out.
		var center: Vector3 = fighter.global_position
		Vfx.sheet(fighter, center + Vector3.UP * 0.4, Vfx.FLIPBOOKS + "splash_white.png", Vector2i(4, 4), 4.5, 0.5, Color(0.6, 0.85, 1.0))
		Vfx.ground_circle(fighter, center, 3.2, Vfx.WATER, 0.5, 0.4)
		for i in 14:
			var angle: float = TAU * i / 14.0
			var out := Vector3(sin(angle), 0.0, cos(angle))
			Vfx.particles(fighter, center + out * 1.5 + Vector3.UP * 0.3, Vfx.WATER_LIGHT, 6, 5.0, 0.5, 8.0, 0.08, out + Vector3.UP * 0.5, 25.0)
		Player.shake_near(fighter, center, 0.06, 0.2, 8.0)
		strike_around(index, center + Vector3.UP, 3.2, 1.5,
				func() -> Array: return [Soaked.new(fighter, b.soaked_time, b.soaked_factor)])


func _ice_fist(index: int) -> void:
	var aim: Vector3 = face_target(2.5)
	var fist: Vector3 = fighter.global_position + Vector3.UP * 1.25 + aim * 1.0
	if index < 2:
		# Ice-coated punch: a puff of frost and flying shards.
		Vfx.particles(fighter, fist, Vfx.ICE, 14, 4.0, 0.35, 4.0, 0.06, aim, 35.0)
		Vfx.debris(fighter, fist, Vfx.ICE, 3, 0.12, 0.8)
		strike_front(index, aim, 1.2, 1.1, 0.0, func() -> Array: return [Slow.new(fighter, 1.2, 0.75)], 1.15)
	else:
		# Ice spikes burst up under the enemy and freeze them.
		var target: Node3D = Aim.target_in_cone(fighter, aim, 3.0, 45.0)
		var spot: Vector3 = target.global_position if target else fighter.global_position + aim * 1.6
		spot.y = fighter.global_position.y
		for i in 5:
			var offset := Vector3(randf_range(-0.6, 0.6), 0.0, randf_range(-0.6, 0.6))
			Vfx.ice_spike(fighter, spot + offset, randf_range(0.9, 1.6), 1.2)
		Vfx.particles(fighter, spot + Vector3.UP * 0.5, Vfx.ICE, 30, 4.0, 0.5, 3.0, 0.08)
		Vfx.flash(fighter, spot + Vector3.UP, Vfx.ICE, 4.0, 6.0, 0.25)
		Player.shake_near(fighter, spot, 0.08, 0.2, 8.0)
		var center: Vector3 = spot + Vector3.UP * 0.8
		strike_around(index, center, 1.4, 4.0, func() -> Array: return [Freeze.new(fighter, 0.8)], 1.2)
