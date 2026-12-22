extends EnvoyMove
## Kova Steelvein, the Ironweaver (Earth branch: metal). A city enforcer who
## fights with metal cables and armour plates, swinging around the arena and
## pulling enemies in.
## Techniques: cable_slam, shrapnel_burst, grapple_line, iron_shell,
## cable_swing, iron_cage, magnetic_field (passive).

const STEEL := Color(0.72, 0.75, 0.8)

var _shell_hits: int = 0
var _shell_left: float = 0.0
var _shell_fx: Node3D = null
var _swing: Leap = null
var _swing_anchor: Vector3
var _cage_target: Node3D = null
var _cage_left: float = 0.0
var _cage_tick: float = 0.0
var _cage_fx: Node3D = null
var _scrap_wait: float = 0.0
var _scrap: Node3D = null


static func steel_material() -> StandardMaterial3D:
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.6, 0.62, 0.66)
	steel.metallic = 1.0
	steel.roughness = 0.3
	return steel


## A steel cable from a to b that stays for `seconds`.
func cable(a: Vector3, b: Vector3, seconds: float) -> void:
	var length: float = maxf(a.distance_to(b), 0.05)
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.025
	mesh.bottom_radius = 0.025
	mesh.height = length
	mesh.radial_segments = 6
	var line := MeshInstance3D.new()
	line.mesh = mesh
	line.material_override = steel_material()
	get_tree().current_scene.add_child(line)
	var axis: Vector3 = (b - a) / length
	var side: Vector3 = axis.cross(Vector3.UP if absf(axis.y) < 0.95 else Vector3.RIGHT).normalized()
	line.global_transform = Transform3D(Basis(side, axis, side.cross(axis)), (a + b) * 0.5)
	free_later(line, seconds)


func _sparks(at: Vector3, count: int = 12) -> void:
	Vfx.particles(fighter, at, Color(1.0, 0.85, 0.5), count, 6.0, 0.25, -8.0, 0.04)


## F  Cable Slam: two metal cables whip down in front of you.
func t_cable_slam() -> void:
	var direction: Vector3 = aim()
	cast(0.5, 0.1)
	if not await wait(0.2):
		return
	var side: Vector3 = direction.cross(Vector3.UP).normalized()
	var center: Vector3 = ground_below(fighter.global_position + direction * reach)
	for s: float in [-0.5, 0.5]:
		var landing: Vector3 = center + side * s
		cable(fighter.global_position + Vector3.UP * 1.4 + side * s * 0.6, landing, 0.25)
		_sparks(landing + Vector3.UP * 0.1, 16)
		Vfx.dust(fighter, landing, 0.8, 10)
	Player.shake_near(fighter, center, 0.08, 0.15, 10.0)
	strike_area(center + Vector3.UP * 0.8, 1.8, damage, 4.0, 2.0, Callable(), true)


## E  Shrapnel Burst: a cone of Amount metal shards (more hit up close).
func t_shrapnel_burst() -> void:
	var direction: Vector3 = aim()
	cast(0.3, 0.4)
	var count: int = maxi(int(amount), 1)
	for i in count:
		var spread: float = lerpf(-18.0, 18.0, float(i) / maxf(count - 1, 1)) + randf_range(-3.0, 3.0)
		var turned: Vector3 = direction.rotated(Vector3.UP, deg_to_rad(spread))
		turned.y = randf_range(-0.05, 0.08)
		shoot(Bolt.Style.METAL, 0.09, 34.0, reach, damage, 1.5, 0.0, Callable(), turned.normalized())
	_sparks(hand(0.6), 20)


## C  Grapple Line: fires a cable (Reach m). Hits an enemy: pulls them in. Hits a
## wall: pulls you to it.
func t_grapple_line() -> void:
	var direction: Vector3 = aim()
	cast(0.35, 0.0)
	var from: Vector3 = hand(0.4)
	var target: Node3D = target_ahead(reach, 10.0)
	if target:
		cable(from, chest_of(target), 0.35)
		strike(target, damage, Vector3.ZERO, [Pull.new(fighter, fighter.global_position + direction * 1.3, 20.0, 0.6)])
		_sparks(chest_of(target))
		return
	var space := fighter.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * reach, 1, [fighter.get_rid()])
	var result: Dictionary = space.intersect_ray(query)
	if result.is_empty():
		cable(from, from + direction * reach, 0.2)
		return
	var hook: Vector3 = result.position
	cable(from, hook, 0.45)
	_sparks(hook)
	var land: Vector3 = ground_below(hook - direction * 1.0)
	_swing = Leap.new(fighter.global_position, land, 0.8, clampf(fighter.global_position.distance_to(land) / 22.0, 0.2, 0.6))
	_swing_anchor = hook
	fighter.start_action(_swing.duration + 0.05, &"dash", 1.0, true)


## Q  Iron Shell: metal plates cover you and block the next Amount hits
## completely (for up to Duration s).
func t_iron_shell() -> void:
	cast(0.3, 0.5)
	_shell_hits = maxi(int(amount), 1)
	_shell_left = duration
	_build_shell()


func _build_shell() -> void:
	if is_instance_valid(_shell_fx):
		_shell_fx.queue_free()
	_shell_fx = Node3D.new()
	fighter.add_child(_shell_fx)
	var steel := steel_material()
	for i in 10:
		var plate := RockShapes.rock(Vector3(0.38, 0.34, 0.08), steel)
		_shell_fx.add_child(plate)
		var angle: float = TAU * i / 10.0
		plate.position = Vector3(sin(angle) * 0.38, 0.55 + (i % 3) * 0.45, cos(angle) * 0.3)
		plate.rotation.y = angle
	_sparks(chest_of(fighter), 20)


func blocks_hit(hit: Hit) -> bool:
	if technique != &"iron_shell" or _shell_hits <= 0 or _shell_left <= 0.0 or hit.is_damage_over_time:
		return false
	_shell_hits -= 1
	_sparks(chest_of(fighter), 24)
	if _shell_hits <= 0 and is_instance_valid(_shell_fx):
		Vfx.debris(fighter, chest_of(fighter), STEEL, 8, 0.15, 1.5)
		_shell_fx.queue_free()
	return true


## Shift  Cable Swing: shoot a cable to a high point and swing Reach m.
func t_cable_swing() -> void:
	var direction: Vector3 = fighter.input_direction()
	if direction == Vector3.ZERO:
		direction = fighter.aim_direction()
	fighter.face(direction)
	var land: Vector3 = ground_below(clear_point(fighter.global_position + Vector3.UP, direction, reach))
	_swing_anchor = (fighter.global_position + land) * 0.5 + Vector3.UP * 7.0
	_swing = Leap.new(fighter.global_position, land, 2.5, 0.55)
	fighter.start_action(0.6, &"dash", 1.0, true)


## R  Iron Cage: a metal cage closes around the enemy for Duration s while
## spikes strike from the bars (Damage in total).
func t_iron_cage() -> void:
	aim()
	cast(0.5, 0.2)
	var target: Node3D = target_ahead(reach, 35.0)
	if target == null:
		return
	_cage_target = target
	_cage_left = duration
	_cage_tick = 0.0
	strike(target, 1.0, Vector3.ZERO, [Root.new(fighter, duration)])
	_cage_fx = Node3D.new()
	get_tree().current_scene.add_child(_cage_fx)
	_cage_fx.global_position = ground_below(target.global_position)
	var steel := steel_material()
	for i in 10:
		var bar := MeshInstance3D.new()
		var rod := CylinderMesh.new()
		rod.top_radius = 0.05
		rod.bottom_radius = 0.06
		rod.height = 2.6
		bar.mesh = rod
		bar.material_override = steel
		_cage_fx.add_child(bar)
		var angle: float = TAU * i / 10.0
		bar.position = Vector3(sin(angle) * 1.0, 1.3, cos(angle) * 1.0)
	for y: float in [0.05, 2.6]:
		var hoop := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.95
		torus.outer_radius = 1.08
		hoop.mesh = torus
		hoop.material_override = steel
		_cage_fx.add_child(hoop)
		hoop.position.y = y
	_cage_fx.position.y -= 3.0
	_cage_fx.create_tween().tween_property(_cage_fx, "position:y", _cage_fx.position.y + 3.0, 0.2).set_trans(Tween.TRANS_BACK)
	Player.shake_near(fighter, _cage_fx.global_position, 0.12, 0.2, 12.0)


func _run_cage(delta: float) -> void:
	_cage_left -= delta
	_cage_tick += delta
	var alive: bool = is_instance_valid(_cage_target)
	if alive and _cage_tick >= 0.5:
		_cage_tick -= 0.5
		var hits: int = maxi(int(duration / 0.5), 1)
		var angle: float = randf() * TAU
		var from: Vector3 = _cage_fx.global_position + Vector3(sin(angle), randf_range(0.6, 1.8), cos(angle))
		Vfx.beam(fighter, from, chest_of(_cage_target), 0.04, STEEL, 0.15)
		_sparks(chest_of(_cage_target), 10)
		strike(_cage_target, damage / hits, Vector3.ZERO)
	if _cage_left <= 0.0 or not alive:
		_cage_left = 0.0
		if is_instance_valid(_cage_fx):
			var sink := _cage_fx.create_tween()
			sink.tween_property(_cage_fx, "position:y", _cage_fx.position.y - 3.0, 0.4)
			sink.tween_callback(_cage_fx.queue_free)


func _tick(delta: float) -> void:
	if _swing:
		cable(chest_of(fighter), _swing_anchor, delta * 1.5)
		if _swing.step(fighter, delta) or fighter.is_knocked_out:
			_swing = null
			fighter.end_action()
	match technique:
		&"iron_shell":
			if _shell_left > 0.0:
				_shell_left -= delta
				if _shell_left <= 0.0 and is_instance_valid(_shell_fx):
					_shell_fx.queue_free()
		&"iron_cage":
			if _cage_left > 0.0:
				_run_cage(delta)
		&"magnetic_field":
			_run_magnet(delta)


## Passive Magnetic Field: every Duration s a scrap of metal is pulled up from
## the ground and orbits you; your next hit flings it at the enemy (Damage).
func _run_magnet(delta: float) -> void:
	if is_instance_valid(_scrap):
		_scrap.rotate_y(delta * 3.0)
		return
	_scrap_wait += delta
	if _scrap_wait < duration:
		return
	_scrap_wait = 0.0
	_scrap = Node3D.new()
	fighter.add_child(_scrap)
	_scrap.position = Vector3.UP * 1.3
	var chunk := RockShapes.rock(Vector3(0.28, 0.12, 0.36), steel_material())
	_scrap.add_child(chunk)
	chunk.position = Vector3(0.75, 0.0, 0.0)
	_sparks(fighter.global_position + Vector3.UP * 0.2, 10)


func on_owner_hit(target: Node, _hit: Hit, _damage_dealt: float = 0.0) -> void:
	if technique != &"magnetic_field" or not is_instance_valid(_scrap) or not (target is Node3D):
		return
	var from: Vector3 = (_scrap.get_child(0) as Node3D).global_position
	_scrap.queue_free()
	_scrap = null
	var aim_at: Vector3 = chest_of(target as Node3D)
	shoot(Bolt.Style.METAL, 0.14, 30.0, 20.0, damage, 3.0, 0.0, Callable(), (aim_at - from).normalized(), from)


func t_magnetic_field() -> void:
	pass
