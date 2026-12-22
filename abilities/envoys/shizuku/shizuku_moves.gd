extends EnvoyMove
## Shizuku Iyashi, the Moonlit Healer (Water branch: healing). A support fighter
## who outlasts opponents by healing and shutting down their skills.
## Techniques: cleansing_wave, mending_stream, chi_block_touch, renewal_pool,
## tide_step, spring_of_life, living_water (passive).

const LIFE := Color(0.4, 1.0, 0.85)

var _pool_spot: Vector3
var _pool_left: float = 0.0
var _pool_tick: float = 0.0
var _calm: float = 0.0
var _regen_tick: float = 0.0


func _heal_percent(percent: float) -> void:
	fighter.heal(fighter.health.max_health * percent)
	Vfx.particles(fighter, fighter.global_position + Vector3.UP * 0.4, LIFE, 10, 1.5, 0.8, 1.0, 0.1, Vector3.UP, 40.0)


## Heavy (F)  Cleansing Wave: a wave that pushes the enemy back and washes Burn, slows,
## stuns and roots off you.
func t_cleansing_wave() -> void:
	var direction: Vector3 = aim()
	cast(0.4, 0.2)
	for id: StringName in [&"burn", &"slow", &"stun", &"root", &"soaked", &"poison", &"dusty", &"blind"]:
		fighter.status_effects.remove(id)
	var wave := Sweeper.create(fighter, fighter.global_position + direction * 0.6, direction, 14.0, reach / 14.0, 1.6)
	var body := MeshInstance3D.new()
	var curl := CylinderMesh.new()
	curl.top_radius = 0.2
	curl.bottom_radius = 0.6
	curl.height = 2.6
	body.mesh = curl
	body.material_override = VfxLook.water_material(0.7, Color(0.3, 0.8, 0.85), 0.8)
	body.rotation.z = PI / 2.0
	body.position = Vector3.UP * 0.5
	wave.add_child(body)
	Vfx.trail(wave, Vfx.WATER_LIGHT, 0.3, 40, 0.4, 4.0)
	wave.on_touch = func(target: Node3D) -> void:
		strike(target, damage, Melee.push_away(wave.global_position, target, 10.0, 2.0, direction))
		Vfx.sheet(wave, target.global_position + Vector3.UP, Vfx.FLIPBOOKS + "splash_white.png", Vector2i(4, 4), 2.0, 0.4, Color(0.7, 1.0, 0.95))
	Vfx.sheet(fighter, fighter.global_position + Vector3.UP * 0.8, Vfx.FLIPBOOKS + "splash_white.png", Vector2i(4, 4), 2.2, 0.4, Color(0.7, 1.0, 0.95))


## Q  Mending Stream: a beam of water (Reach m). (In team modes it would heal
## allies; for now it hits enemies.)
func t_mending_stream() -> void:
	aim()
	cast(0.35, 0.3)
	var from: Vector3 = hand(0.5)
	var target: Node3D = target_ahead(reach, 15.0)
	var end: Vector3 = chest_of(target) if target else clear_point(from, fighter.aim_direction(), reach)
	Vfx.beam(fighter, from, end, 0.14, Vfx.WATER, 0.35)
	Vfx.beam(fighter, from, end, 0.05, LIFE, 0.3)
	Vfx.sheet(fighter, end, Vfx.FLIPBOOKS + "splash_white.png", Vector2i(4, 4), 1.4, 0.35, Color(0.7, 1.0, 0.95))
	if target:
		strike(target, damage, (end - from).normalized() * 3.0)


## E  Chi Block Touch: glowing hands strike pressure points: the enemy can't
## use skills for Duration s.
func t_chi_block_touch() -> void:
	var direction: Vector3 = aim()
	cast(0.4, 0.3)
	for side: float in [-0.25, 0.25]:
		var palm := Node3D.new()
		fighter.add_child(palm)
		palm.position = Vector3(side, 1.2, -0.5)
		glow_ball(palm, LIFE, 0.1, 1.0)
		free_later(palm, 0.4)
	if not await wait(0.18):
		return
	for target: Node3D in Melee.targets_in_front(fighter, direction, reach, 1.1):
		strike(target, damage, direction * 1.5, [Silence.new(fighter, duration)])
		for i in 3:
			Vfx.burst(fighter, chest_of(target) + Vector3(randf_range(-0.3, 0.3), randf_range(-0.4, 0.4), 0), 0.25, LIFE, 0.2)


## R (C key)  Renewal Pool: a glowing pool (Reach m) that heals you Amount of your
## health per second (0.04 = 4%) while you stand in it, for Duration s.
func t_renewal_pool() -> void:
	cast(0.3, 0.5)
	_pool_spot = ground_below(fighter.global_position)
	_pool_left = duration
	_pool_tick = 0.0
	ring(_pool_spot, reach, LIFE, duration, 0.45)
	var light := OmniLight3D.new()
	light.light_color = LIFE
	light.light_energy = 1.8
	light.omni_range = reach * 2.0
	get_tree().current_scene.add_child(light)
	light.global_position = _pool_spot + Vector3.UP * 0.5
	free_later(light, duration)
	Vfx.sheet(fighter, _pool_spot + Vector3.UP * 0.3, Vfx.FLIPBOOKS + "splash_white.png", Vector2i(4, 4), reach * 1.5, 0.5, Color(0.6, 1.0, 0.9))


## Shift  Tide Step: a quick water step (Reach m) that heals Amount (0.03 = 3%).
func t_tide_step() -> void:
	var direction: Vector3 = dash(reach, 0.2)
	_heal_percent(amount)
	free_later(Vfx.trail(fighter, Vfx.WATER_LIGHT, 0.2, 20, 0.3, 3.0), 0.3)
	Vfx.sheet(fighter, fighter.global_position + Vector3.UP * 0.5 - direction * 0.5, Vfx.FLIPBOOKS + "splash_white.png", Vector2i(4, 4), 1.5, 0.35, Color(0.7, 1.0, 0.95))


## Ultimate (R)  Spring of Life: a burst of healing water heals you Amount (0.4 = 40%) and
## hurts enemies within Reach m.
func t_spring_of_life() -> void:
	cast(0.6, 0.0)
	var center: Vector3 = fighter.global_position
	Vfx.column(fighter, center, 1.2, 5.0, Vfx.WATER, 0.8)
	Vfx.sheet(fighter, center + Vector3.UP * 1.0, Vfx.FLIPBOOKS + "splash_white.png", Vector2i(4, 4), 5.0, 0.6, Color(0.6, 1.0, 0.9))
	Vfx.particles(fighter, center + Vector3.UP, LIFE, 50, 6.0, 1.0, -4.0, 0.12)
	Vfx.flash(fighter, center + Vector3.UP, LIFE, 8.0, 10.0, 0.4)
	_heal_percent(amount)
	strike_area(center + Vector3.UP, reach, damage, 8.0, 3.0, Callable(), true)


func _tick(delta: float) -> void:
	match technique:
		&"renewal_pool":
			if _pool_left > 0.0:
				_pool_left -= delta
				_pool_tick += delta
				if _pool_tick >= 0.5:
					_pool_tick -= 0.5
					if fighter.global_position.distance_to(_pool_spot) <= reach and not fighter.is_knocked_out:
						_heal_percent(amount * 0.5)
		&"living_water":
			_calm += delta
			if _calm >= duration and not fighter.is_knocked_out and fighter.health.current < fighter.health.max_health:
				_regen_tick += delta
				if _regen_tick >= 1.0:
					_regen_tick -= 1.0
					fighter.heal(fighter.health.max_health * amount)


## Passive Living Water: after Duration s without taking damage, heal Amount
## of your health per second (0.02 = 2%).
func on_owner_hurt(_hit: Hit, _taken: float) -> void:
	if technique == &"living_water":
		_calm = 0.0
		_regen_tick = 0.0


func t_living_water() -> void:
	pass
