extends EnvoyMove
## Soren Highwind, the Skyborne (Air branch: true flight). A free-spirited rebel
## who flies without help and fights mostly from above.
## Techniques: dive_bomb, air_lance, vacuum_pocket, true_flight, air_skip,
## sky_sovereign, weightless (passive).

var _skips: int = 0
var _diving: bool = false
var _dive: Leap = null
var _pocket_target: Node3D = null
var _pocket_left: float = 0.0
var _pocket_fx: Node3D = null
var _flight_height_before: float = -1.0
var _flight_left: float = 0.0


## F  Dive Bomb: from the air, a spinning dive at the enemy (from the ground
## you hop up first). Knocks down everyone within Reach m of the landing.
func t_dive_bomb() -> void:
	var direction: Vector3 = aim()
	var target: Node3D = target_ahead(12.0, 40.0)
	var land: Vector3 = ground_below(target.global_position) if target else ground_below(clear_point(fighter.global_position + Vector3.UP, direction, 7.0))
	var height: float = 3.0 if fighter.is_on_floor() else 1.0
	var seconds: float = clampf(fighter.global_position.distance_to(land) / 16.0, 0.3, 0.7)
	_dive = Leap.new(fighter.global_position, land, height, seconds)
	_diving = true
	fighter.flight_time_left = 0.0
	fighter.start_action(seconds + 0.2, &"dash", 1.0, true)
	Vfx.wind_trails(fighter, 4, 0.7, Vfx.AIR, seconds, Vector3.UP, 2.0)


func _land_dive() -> void:
	_diving = false
	fighter.end_action()
	var center: Vector3 = fighter.global_position + Vector3.UP * 0.5
	Vfx.swirl(fighter, fighter.global_position, reach, Vfx.AIR, 0.5, 0.3)
	Vfx.dust(fighter, fighter.global_position, reach, 40)
	Player.shake_near(fighter, center, 0.15, 0.25, 12.0)
	strike_area(center, reach, damage, 6.0, 4.0, func() -> Array: return [Stun.new(fighter, 0.6)], true)


## E  Air Lance: a long, thin spear of compressed air.
func t_air_lance() -> void:
	aim()
	cast(0.25, 0.6)
	var bolt := shoot(Bolt.Style.AIR, 0.14, 48.0, reach, damage, 4.0)
	if bolt.has_node("Mesh"):
		(bolt.get_node("Mesh") as Node3D).scale = Vector3(0.6, 0.6, 5.0)
	Vfx.wind_trails(bolt, 2, 0.15, Vfx.AIR, 0.0, Vector3.BACK, 2.5)


## C  Vacuum Pocket: thin air around the enemy for Duration s: slows them
## (Amount = speed left, 0.7 = 30% slower) and drains 15 energy.
func t_vacuum_pocket() -> void:
	aim()
	cast(0.3, 0.5)
	var target: Node3D = target_ahead(reach, 30.0)
	if target == null:
		Vfx.swirl(fighter, spot_ahead(reach), 1.2, Vfx.AIR, 0.4, 0.8)
		return
	strike(target, damage, Vector3.ZERO, [Slow.new(fighter, duration, amount)])
	if target is Player:
		(target as Player).energy.current = maxf((target as Player).energy.current - 15.0, 0.0)
	_pocket_target = target
	_pocket_left = duration
	if is_instance_valid(_pocket_fx):
		_pocket_fx.queue_free()
	_pocket_fx = Vfx.wind_trails(target, 5, 1.0, Vfx.AIR, duration, Vector3.UP, 2.4)


## Q  True Flight: fly freely for Duration s, up to Reach m high (Space climbs).
func t_true_flight() -> void:
	if _flight_height_before < 0.0:
		_flight_height_before = fighter.flight_max_height
	fighter.flight_max_height = reach
	fighter.start_flight(duration)
	fighter.velocity.y = 8.0
	_flight_left = duration
	Vfx.swirl(fighter, fighter.global_position, 1.6, Vfx.AIR, 0.5, 0.4)
	Vfx.wind_trails(fighter, 5, 0.8, Vfx.AIR, duration, Vector3.DOWN, 2.0)


## Shift  Air Skip: a quick dash (Reach m). In the air you can skip up to
## Amount times in a row before the cooldown starts.
func t_air_skip() -> void:
	if not fighter.is_on_floor():
		_skips += 1
	var direction: Vector3 = dash(reach, 0.18)
	Vfx.swirl(fighter, fighter.global_position + Vector3.UP * 0.8, 0.8, Vfx.AIR, 0.25, 0.3)
	Vfx.wind_trails(fighter, 3, 0.5, Vfx.AIR, 0.3, -direction, 2.0)
	if not fighter.is_on_floor():
		fighter.velocity.y = maxf(fighter.velocity.y, 0.5)


func get_cooldown() -> float:
	if technique == &"air_skip" and not fighter.is_on_floor() and _skips < int(amount):
		return 0.15  # More skips left in the air.
	return super()


## R  Sky Sovereign: rise above the arena and rain air spears (Damage each)
## down on the enemy for Duration s.
func t_sky_sovereign() -> void:
	if _flight_height_before < 0.0:
		_flight_height_before = fighter.flight_max_height
	fighter.flight_max_height = 9.0
	fighter.start_flight(duration + 1.0)
	_flight_left = duration + 1.0
	fighter.velocity.y = 11.0
	Vfx.swirl(fighter, fighter.global_position, 2.5, Vfx.AIR, 0.6, 0.5)
	if not await wait(0.6):
		return
	var time: float = 0.0
	while time < duration:
		var target: Node3D = target_ahead(30.0, 60.0)
		var spot: Vector3 = ground_below(target.global_position) if target else spot_ahead(18.0, 60.0)
		spot += Vector3(randf_range(-1.5, 1.5), 0.0, randf_range(-1.5, 1.5))
		var from: Vector3 = fighter.global_position + Vector3.UP * 1.5 + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
		var spear := shoot(Bolt.Style.AIR, 0.16, 40.0, 40.0, damage, 2.0, 1.0, Callable(), (spot + Vector3.UP * 0.5 - from).normalized(), from)
		if spear.has_node("Mesh"):
			(spear.get_node("Mesh") as Node3D).scale = Vector3(0.6, 0.6, 4.0)
		fighter.flight_time_left = maxf(fighter.flight_time_left, 0.6)
		if not await wait(0.4):
			return
		time += 0.4


func _tick(delta: float) -> void:
	match technique:
		&"dive_bomb":
			if _diving and _dive:
				if randf() < 0.3:
					Vfx.swirl(fighter, fighter.global_position + Vector3.UP, 0.6, Vfx.AIR, 0.1, 0.2)
				if _dive.step(fighter, delta) or fighter.is_knocked_out:
					_land_dive()
		&"air_skip":
			if fighter.is_on_floor():
				_skips = 0
		&"vacuum_pocket":
			if _pocket_left > 0.0:
				_pocket_left -= delta
		&"true_flight", &"sky_sovereign":
			if _flight_left > 0.0:
				_flight_left -= delta
				if _flight_left <= 0.0 and _flight_height_before >= 0.0:
					fighter.flight_max_height = _flight_height_before
					_flight_height_before = -1.0
		&"weightless":
			# Falls slowly (no hard landings).
			if not fighter.is_on_floor() and fighter.flight_time_left <= 0.0 and fighter.velocity.y < -6.0:
				fighter.velocity.y = -6.0


## Passive Weightless: falls slowly and deals Amount more damage (0.1 = +10%)
## while in the air.
func damage_multiplier() -> float:
	if technique == &"weightless" and fighter and not fighter.is_on_floor():
		return 1.0 + amount
	return 1.0


func t_weightless() -> void:
	pass
