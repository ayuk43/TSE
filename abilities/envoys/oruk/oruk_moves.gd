extends EnvoyMove
## Oruk Cindermaul, the Magmalord (Earth branch: lava). A volcano monk who
## melts the arena floor into lava. Slow and heavy, but controls space better
## than anyone. Water and ice put his lava out (it cools into rock).
## Techniques: magma_hammer, lava_glob, molten_floor, cooling_crust,
## magma_surf, eruption, heat_core (passive).

const MAGMA := Color(1.0, 0.38, 0.08)

var _surf_drop: float = 0.0
var _heal_tick: float = 0.0


## F  Magma Hammer: a smash that splashes lava in a small circle (Reach m).
func t_magma_hammer() -> void:
	var direction: Vector3 = aim()
	cast(0.6, 0.1)
	if not await wait(0.3):
		return
	var center: Vector3 = ground_below(fighter.global_position + direction * 1.4)
	Vfx.burst(fighter, center + Vector3.UP * 0.4, reach * 0.6, MAGMA, 0.3)
	Vfx.particles(fighter, center + Vector3.UP * 0.3, MAGMA, 30, 6.0, 0.7, -12.0, 0.12)
	Vfx.debris(fighter, center + Vector3.UP * 0.2, Color(0.2, 0.1, 0.06), 10, 0.2, reach)
	Player.shake_near(fighter, center, 0.15, 0.25, 12.0)
	strike_area(center + Vector3.UP * 0.8, reach, damage, 6.0, 3.0, func() -> Array: return [Burn.new(fighter, 2.0, 3.0)], true)
	lava_pool(center, reach * 0.7, amount, 6.0)


## E  Lava Glob: a blob of lava that leaves a burning puddle for Duration s.
func t_lava_glob() -> void:
	aim()
	cast(0.35, 0.4)
	var glob := shoot(Bolt.Style.LAVA, 0.3, 20.0, reach, damage, 3.0, 0.0, func() -> Array: return [Burn.new(fighter, 2.0, 2.0)])
	glob.on_end = func(at: Vector3) -> void:
		lava_pool(ground_below(at), 1.4, duration, 6.0)


## C  Molten Floor: turns a Reach m area into lava for Duration s: Damage per
## second and slows (Amount = speed left).
func t_molten_floor() -> void:
	aim()
	cast(0.45, 0.2)
	var spot: Vector3 = spot_ahead(10.0, 35.0)
	Vfx.dust(fighter, spot, reach, 20)
	if not await wait(0.2):
		return
	lava_pool(spot, reach, duration, damage, amount)
	Vfx.burst(fighter, spot + Vector3.UP * 0.4, reach * 0.6, MAGMA, 0.3)


## Q  Cooling Crust: hardens nearby lava (within Reach m) into rock walls that
## block attacks for Duration s. With no lava near, raises one wall in front.
func t_cooling_crust() -> void:
	var direction: Vector3 = aim()
	cast(0.35, 0.2)
	var made: int = 0
	for node: Node in get_tree().get_nodes_in_group(&"lava"):
		var pool := node as DamageZone
		if pool == null or pool.is_queued_for_deletion():
			continue
		var spot: Vector3 = ground_below(pool.global_position)
		if spot.distance_to(fighter.global_position) > reach:
			continue
		var radius: float = pool.get_meta(&"radius", 1.5)
		var facing: Vector3 = (spot - fighter.global_position).normalized()
		TerrainPiece.create_box(fighter, spot, facing if facing.length() > 0.1 else direction, Vector3(radius * 2.0, 2.4, 0.9), TerrainPiece.Substance.EARTH, 120.0, duration)
		Vfx.smoke(fighter, spot + Vector3.UP, Color(0.6, 0.6, 0.6), 8, 1.6, 1.2, 1.2)
		pool.queue_free()
		made += 1
	if made == 0:
		var spot: Vector3 = ground_below(fighter.global_position + direction * 2.2)
		TerrainPiece.create_box(fighter, spot, direction, Vector3(3.0, 2.4, 0.9), TerrainPiece.Substance.EARTH, 120.0, duration)
		Vfx.smoke(fighter, spot + Vector3.UP, Color(0.55, 0.5, 0.48), 8, 1.6, 1.2, 1.2)


## Shift  Magma Surf: ride a wave of lava Reach m forward, leaving a lava trail
## that lasts Duration s.
func t_magma_surf() -> void:
	dash(reach, 0.5, Vector3.ZERO, func(target: Node3D) -> void:
		strike(target, 6.0, Vector3.UP * 3.0, [Burn.new(fighter, 2.0, 2.0)]))
	_surf_drop = 0.0
	free_later(Vfx.trail(fighter, MAGMA, 0.3, 40, 0.5, -2.0), 0.6)


## R  Eruption: the floor cracks open into rivers of lava toward the enemy for
## Duration s, and the ground under them explodes (Damage).
func t_eruption() -> void:
	var direction: Vector3 = aim()
	cast(0.8, 0.0)
	Player.shake_near(fighter, fighter.global_position, 0.25, 0.6, 25.0)
	var target: Node3D = target_ahead(24.0, 45.0)
	if not await wait(0.3):
		return
	var start: Vector3 = fighter.global_position
	for river in 3:
		var heading: Vector3 = direction.rotated(Vector3.UP, deg_to_rad((river - 1) * 28.0))
		for step in 8:
			var spot: Vector3 = ground_below(start + heading * (2.0 + step * 1.9) + Vector3.UP)
			lava_pool(spot, 1.1, duration, 8.0, 1.0, step % 3 == 0)
		if not await wait(0.08):
			return
	var blast: Vector3 = ground_below(target.global_position) if is_instance_valid(target) else ground_below(start + direction * 10.0)
	Vfx.column(fighter, blast, 1.6, 7.0, MAGMA, 0.8)
	Vfx.burst(fighter, blast + Vector3.UP, 2.5, MAGMA, 0.4)
	Vfx.debris(fighter, blast + Vector3.UP * 0.5, Color(0.2, 0.1, 0.06), 16, 0.3, 3.0)
	strike_area(blast + Vector3.UP, reach, damage, 6.0, 9.0, func() -> Array: return [Burn.new(fighter, 3.0, 4.0)], true)


func _tick(delta: float) -> void:
	match technique:
		&"magma_surf":
			if is_dashing():
				_surf_drop -= delta
				if _surf_drop <= 0.0:
					_surf_drop = 0.1
					lava_pool(ground_below(fighter.global_position), 0.9, duration, 6.0, 1.0, false)
		&"heat_core":
			if _standing_in_lava() and not fighter.is_knocked_out and fighter.health.current < fighter.health.max_health:
				_heal_tick += delta
				if _heal_tick >= 1.0:
					_heal_tick -= 1.0
					fighter.heal(fighter.health.max_health * amount)
			else:
				_heal_tick = 0.0


func _standing_in_lava() -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"lava"):
		var pool := node as Node3D
		if pool and Vector2(pool.global_position.x - fighter.global_position.x, pool.global_position.z - fighter.global_position.z).length() <= float(pool.get_meta(&"radius", 1.0)):
			return true
	return false


## Passive Heat Core: lava (anyone's) never hurts you, and standing in it heals
## Amount of your health per second (0.02 = 2%).
func ignores_zone(zone: Node) -> bool:
	return technique == &"heat_core" and zone is DamageZone and (zone as DamageZone).tag == &"lava"


func t_heat_core() -> void:
	pass
