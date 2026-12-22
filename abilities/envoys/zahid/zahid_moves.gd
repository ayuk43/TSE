extends EnvoyMove
## Zahid Duneveil, the Sandstorm (Earth branch: sand). A desert wanderer who
## blinds and traps enemies, then strikes from inside the dust.
## Techniques: dune_wave, sand_blast, quicksand_pit, sand_veil, sand_sail,
## desert_tempest, shifting_sands (passive).

const SAND := Color(0.86, 0.74, 0.5)

var _pit_spot: Vector3
var _pit_left: float = 0.0
var _pit_time: Dictionary = {}  # target -> seconds inside
var _veil_left: float = 0.0
var _veil_tick: float = 0.0
var _storm_left: float = 0.0
var _storm_tick: float = 0.0
var _step_wait: float = 0.0
var _trail_wait: float = 0.0


## Sand in the eyes: a human gets a dusty screen; a bot loses track of you.
func _sand_eyes(target: Node3D, seconds: float, heavy_for_people: bool = false) -> void:
	if not target.get("status_effects"):
		return
	var human: bool = target is Player and (target as Player).controller == null
	var strength: float = 0.85 if (heavy_for_people or not human) else 0.45
	(target.status_effects as StatusEffects).apply(Blind.new(fighter, seconds, SAND, strength))


## F  Dune Wave: a wave of sand that knocks the enemy down (Reach m).
func t_dune_wave() -> void:
	var direction: Vector3 = aim()
	cast(0.45, 0.1)
	if not await wait(0.15):
		return
	var wave := Sweeper.create(fighter, fighter.global_position + direction * 0.8, direction, 14.0, reach / 14.0, 1.6)
	var hump := MeshInstance3D.new()
	var dune := SphereMesh.new()
	dune.radius = 1.0
	dune.height = 1.0
	hump.mesh = dune
	hump.material_override = VfxLook.rock_material(Color(0.95, 0.82, 0.58), 0.35)
	hump.scale = Vector3(1.6, 0.8, 0.8)
	wave.add_child(hump)
	Vfx.trail(wave, Vfx.DUST, 0.8, 50, 0.6, 0.5)
	wave.on_touch = func(target: Node3D) -> void:
		strike(target, damage, Melee.push_away(wave.global_position, target, 7.0, 3.0, direction), [Stun.new(fighter, 0.5)], true)
		Vfx.dust(wave, target.global_position, 1.2, 14)


## E  Sand Blast: a burst of sand that blinds for Duration s.
func t_sand_blast() -> void:
	aim()
	cast(0.3, 0.5)
	var blast := shoot(Bolt.Style.SAND, 0.35, 24.0, reach, damage, 2.0)
	blast.on_hit = func(target: Node, _hit: Hit) -> void:
		if target is Node3D:
			_sand_eyes(target as Node3D, duration, true)
	blast.on_end = func(at: Vector3) -> void:
		Vfx.dust(fighter, ground_below(at), 1.4, 18)


## C  Quicksand Pit: a pit (Reach m) for Duration s that slows (Amount = speed
## left); anyone still in it after 1 s is held in place for 1 s.
func t_quicksand_pit() -> void:
	aim()
	cast(0.4, 0.3)
	_pit_spot = spot_ahead(10.0, 35.0)
	_pit_left = duration
	_pit_time.clear()
	ring(_pit_spot, reach, Color(0.55, 0.42, 0.25), duration, 0.85)
	ring(_pit_spot, reach * 0.55, Color(0.35, 0.26, 0.15), duration, 0.85)
	Vfx.swirl(fighter, _pit_spot, reach * 0.8, Vfx.DUST, duration, 0.15)
	Vfx.dust(fighter, _pit_spot, reach, 24)
	for target: Node3D in Melee.find_targets(fighter, _pit_spot + Vector3.UP * 0.8, reach, _pit_spot + Vector3.UP * 0.8):
		strike(target, damage)


func _run_pit(delta: float) -> void:
	_pit_left -= delta
	var center: Vector3 = _pit_spot + Vector3.UP * 0.8
	for target: Node3D in Melee.find_targets(fighter, center, reach, center):
		if not target.get("status_effects"):
			continue
		var inside: float = float(_pit_time.get(target, 0.0)) + delta
		_pit_time[target] = inside
		var effects: StatusEffects = target.status_effects
		effects.apply(Slow.new(fighter, 0.3, amount))
		if inside >= 1.0 and inside - delta < 1.0:
			effects.apply(Root.new(fighter, 1.0))
			Vfx.dust(fighter, target.global_position, 0.8, 10)


## Q  Sand Veil: a sandstorm around you (Reach m) for Duration s; enemies inside
## lose track of you.
func t_sand_veil() -> void:
	cast(0.3, 0.6)
	_veil_left = duration
	_veil_tick = 0.0
	Vfx.dust(fighter, fighter.global_position, reach, 40)


## Shift  Sand Sail: glide fast across the floor (Reach m) on a sheet of sand.
func t_sand_sail() -> void:
	dash(reach, 0.4)
	_trail_wait = 0.0
	Vfx.dust(fighter, fighter.global_position, 1.0, 14)


## R  Desert Tempest: an arena-wide sandstorm for Duration s. You are invisible
## except for your footprints; everyone else is dusted and hurt (Damage total).
func t_desert_tempest() -> void:
	cast(0.5, 0.0)
	_storm_left = duration
	_storm_tick = 0.0
	fighter.set_body_visible(false)
	Vfx.dust(fighter, fighter.global_position, 6.0, 80)
	Player.shake_near(fighter, fighter.global_position, 0.1, 0.4, 30.0)


func _run_storm(delta: float) -> void:
	_storm_left -= delta
	_storm_tick += delta
	_step_wait -= delta
	if _step_wait <= 0.0:
		_step_wait = 0.35
		if fighter.horizontal_speed() > 0.5:
			ring(ground_below(fighter.global_position), 0.22, Color(0.3, 0.22, 0.12), 1.6, 0.8)
		var swirl_at: Vector3 = fighter.global_position + Vector3(randf_range(-8, 8), 0.0, randf_range(-8, 8))
		Vfx.dust(fighter, swirl_at, 3.0, 20)
		Vfx.smoke(fighter, swirl_at + Vector3.UP, SAND, 6, 3.0, 0.6, 1.6)
	if _storm_tick >= 1.0:
		_storm_tick -= 1.0
		var center: Vector3 = chest_of(fighter)
		for target: Node3D in Melee.find_targets(fighter, center, 22.0, center, true):
			_sand_eyes(target, 1.1)
			var hit := Hit.new(scaled(damage) / maxf(duration, 1.0), fighter)
			hit.is_damage_over_time = true
			Hit.deliver(target, hit)
	if _storm_left <= 0.0 or fighter.is_knocked_out:
		_storm_left = 0.0
		fighter.set_body_visible(true)


func _tick(delta: float) -> void:
	match technique:
		&"quicksand_pit":
			if _pit_left > 0.0:
				_run_pit(delta)
		&"sand_veil":
			if _veil_left > 0.0:
				_veil_left -= delta
				_veil_tick -= delta
				if _veil_tick <= 0.0:
					_veil_tick = 0.25
					Vfx.dust(fighter, fighter.global_position, reach, 14)
					Vfx.smoke(fighter, chest_of(fighter), SAND, 4, reach, 0.4, 1.0)
					var center: Vector3 = chest_of(fighter)
					for target: Node3D in Melee.find_targets(fighter, center, reach, center):
						_sand_eyes(target, 0.5)
		&"desert_tempest":
			if _storm_left > 0.0:
				_run_storm(delta)
		&"shifting_sands":
			_run_trail(delta)


## Passive Shifting Sands: your dashes leave sand trails that slow enemies
## (Amount = speed left, 0.85 = 15% slower) for Duration s.
func _run_trail(delta: float) -> void:
	if not fighter.is_doing_action() or fighter.action_pose != &"dash":
		return
	_trail_wait -= delta
	if _trail_wait > 0.0:
		return
	_trail_wait = 0.08
	var spot: Vector3 = ground_below(fighter.global_position)
	var shape := SphereShape3D.new()
	shape.radius = 0.9
	var zone := DamageZone.create(fighter, shape, spot + Vector3.UP * 0.5, fighter)
	zone.damage_per_tick = 0.0
	zone.tick_interval = 0.3
	zone.lifetime = duration
	var slow: float = amount
	zone.make_effects = func() -> Array: return [Slow.new(fighter, 0.5, slow)]
	ring(spot, 0.7, Color(0.8, 0.68, 0.45), duration, 0.6)


func t_shifting_sands() -> void:
	pass
