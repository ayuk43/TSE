class_name EnvoyMove
extends ElementMove
## Base for the sub-element envoys' moves (Zarek, Dax, Kova...). Each envoy has
## ONE script (abilities/envoys/<name>/<name>_moves.gd) used by all of its
## move nodes; `technique` says which move a node is, and its numbers are set
## on the node itself: open the envoy's kit scene, click a move, and change
## Damage / Cooldown Time / Reach / Duration / Amount in the Inspector.
##
## This file holds the shared tools: aiming, hitting, projectiles, dashes,
## blinks and lava pools.

## Which technique this node is (the envoy script has a t_<technique>() for it).
@export var technique: StringName = &""

@export_group("Numbers")
@export var damage: float = 10.0
@export var cooldown_time: float = 3.0
## Range or radius in metres (what it means depends on the technique).
@export var reach: float = 8.0
## Seconds (how long it lasts).
@export var duration: float = 1.0
## One extra number (see the technique's description in the kit scene).
@export var amount: float = 0.0

var _dash_time: float = 0.0
var _dash_length: float = 0.0
var _dash_velocity: Vector3
var _dash_touch: Callable = Callable()
var _dash_hit: Array[Node3D] = []
var _dash_through: bool = false
var _dash_end: Callable = Callable()


func setup(owner_fighter: Player) -> void:
	super(owner_fighter)
	# Numbers from data/combat_tuning.tres win over the ones on the node.
	var envoy: EnvoyTuning = owner_fighter.envoy_tuning()
	var numbers: MoveNumbers = envoy.for_slot(slot) if envoy else null
	if numbers:
		damage = numbers.damage
		cooldown_time = numbers.cooldown
		reach = numbers.reach
		duration = numbers.duration
		amount = numbers.amount


func _cooldown_seconds() -> float:
	return cooldown_time


func use() -> bool:
	if slot == Slot.PASSIVE:
		return false  # Passives are always on.
	return super()


func _perform() -> void:
	var method: String = "t_" + String(technique)
	if has_method(method):
		call(method)
	else:
		push_warning("%s: no technique %s" % [move_name, technique])


func _physics_process(delta: float) -> void:
	if fighter == null:
		return
	if _dash_length > 0.0:
		_update_dash(delta)
	_tick(delta)


## Override for things that run every frame (passives, lingering moves).
func _tick(_delta: float) -> void:
	pass


# ---------------------------------------------------------------- aiming

## Faces where you aim and returns that flat direction.
func aim() -> Vector3:
	var direction: Vector3 = fighter.aim_direction()
	fighter.face(direction)
	return direction


## Starts the cast pose for `seconds` (you walk at `move_factor` speed).
func cast(seconds: float, move_factor: float = 0.3, pose: StringName = &"cast") -> void:
	fighter.start_action(seconds, pose, move_factor)


## Chest height, a little in front (where hand attacks come from).
func hand(forward: float = 0.6) -> Vector3:
	return Bolt.muzzle(fighter, forward)


func chest_of(node: Node3D) -> Vector3:
	return node.global_position + Vector3.UP * 1.1


## The enemy roughly in front within `max_range` (null if none).
func target_ahead(max_range: float, angle: float = 30.0) -> Node3D:
	return Aim.target_in_cone(fighter, fighter.aim_direction(), max_range, angle)


## Where a placed move lands: on the enemy in front, else `max_range` * 0.7
## ahead (stopping before walls). Always on the ground.
func spot_ahead(max_range: float, angle: float = 30.0) -> Vector3:
	var target: Node3D = target_ahead(max_range, angle)
	if target:
		return ground_below(target.global_position)
	var flat: Vector3 = fighter.aim_direction()
	return ground_below(clear_point(fighter.global_position + Vector3.UP, flat, max_range * 0.7))


## How far you can go from `from` along `direction` before a wall (up to `distance`).
func clear_point(from: Vector3, direction: Vector3, distance: float) -> Vector3:
	var space := fighter.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * distance, Melee.WALL_MASK, [fighter.get_rid()])
	var result: Dictionary = space.intersect_ray(query)
	if result.is_empty():
		return from + direction * distance
	return (result.position as Vector3) - direction * 0.6


## The floor under a point (or the point itself if there is no floor).
func ground_below(point: Vector3) -> Vector3:
	var space := fighter.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 2.0, point + Vector3.DOWN * 30.0, 1)
	var result: Dictionary = space.intersect_ray(query)
	return result.position if not result.is_empty() else point


# ---------------------------------------------------------------- hitting

## Hits one target. Returns the damage dealt.
func strike(target: Node3D, dmg: float, knockback: Vector3 = Vector3.ZERO, effects: Array = [], finisher: bool = false) -> float:
	if not is_instance_valid(target):
		return 0.0
	var hit := Hit.new(scaled(dmg), fighter, knockback)
	hit.is_finisher = finisher
	for effect: StatusEffect in effects:
		hit.effects.append(effect)
	return Hit.deliver(target, hit)


## Hits everyone within `radius` of `center`. `make_effects` (optional) gives
## fresh effects per target. Returns who was hit.
func strike_area(center: Vector3, radius: float, dmg: float, push: float = 0.0, lift: float = 0.0,
		make_effects: Callable = Callable(), finisher: bool = false) -> Array[Node3D]:
	var hit_list: Array[Node3D] = Melee.find_targets(fighter, center, radius, center)
	for target: Node3D in hit_list:
		var effects: Array = make_effects.call() if make_effects.is_valid() else []
		strike(target, dmg, Melee.push_away(center, target, push, lift, fighter.aim_direction()), effects, finisher)
	return hit_list


## Hits everyone in front within `max_range` and `angle` degrees either side.
func strike_cone(max_range: float, angle: float, dmg: float, push: float = 0.0, lift: float = 0.0,
		make_effects: Callable = Callable()) -> Array[Node3D]:
	var flat: Vector3 = fighter.aim_direction()
	var chest: Vector3 = chest_of(fighter)
	var hit_list: Array[Node3D] = []
	for target: Node3D in Melee.find_targets(fighter, chest, max_range, chest):
		var to: Vector3 = target.global_position - fighter.global_position
		to.y = 0.0
		if to.length() > 0.3 and rad_to_deg(flat.angle_to(to.normalized())) > angle:
			continue
		hit_list.append(target)
		var effects: Array = make_effects.call() if make_effects.is_valid() else []
		strike(target, dmg, Melee.push_away(fighter.global_position, target, push, lift, flat), effects)
	return hit_list


## Fires a projectile from the hands where you aim (or along `direction`).
func shoot(style: Bolt.Style, size: float, speed: float, max_range: float, dmg: float, push: float = 0.0,
		explosion: float = 0.0, make_effects: Callable = Callable(), direction: Vector3 = Vector3.ZERO,
		from: Vector3 = Vector3.INF) -> Projectile:
	var start: Vector3 = hand() if from == Vector3.INF else from
	var dir: Vector3 = direction if direction != Vector3.ZERO else Aim.direction(fighter, start, max_range)
	var bolt := Bolt.fire(fighter, start, dir, style, size, speed, max_range, scaled(dmg), push, explosion)
	bolt.make_effects = make_effects
	return bolt


## Stops a fighter's current swing or cast (Soul Push).
func interrupt(target: Node3D) -> void:
	if target is Player:
		(target as Player).end_action()
		(target as Player).combo.cancel()


## Health left as a fraction (1 = full).
func health_fraction(target: Node3D) -> float:
	if target and "health" in target and target.health:
		return target.health.current / maxf(target.health.max_health, 1.0)
	return 1.0


# ---------------------------------------------------------------- moving

## Dashes `distance` metres over `seconds` (WASD direction, else aim).
## on_touch.call(target) runs once per enemy touched. pass_through = go
## through fighters. on_end runs when it finishes.
func dash(distance: float, seconds: float, direction: Vector3 = Vector3.ZERO, on_touch: Callable = Callable(),
		pass_through: bool = false, on_end: Callable = Callable()) -> Vector3:
	var dir: Vector3 = direction
	if dir == Vector3.ZERO:
		dir = fighter.input_direction()
	if dir == Vector3.ZERO:
		dir = fighter.aim_direction()
	dir = Vector3(dir.x, 0.0, dir.z).normalized()
	fighter.face(dir)
	fighter.start_action(seconds, &"dash", 1.0, true)
	_dash_time = 0.0
	_dash_length = seconds
	_dash_velocity = dir * distance / maxf(seconds, 0.01)
	_dash_touch = on_touch
	_dash_end = on_end
	_dash_hit.clear()
	_dash_through = pass_through
	if pass_through:
		fighter.collision_mask = 1  # Walls and floor only (set_fighter restores 5).
	return dir


func is_dashing() -> bool:
	return _dash_length > 0.0


func _update_dash(delta: float) -> void:
	_dash_time += delta
	fighter.velocity = _dash_velocity
	fighter.move_and_slide()
	if _dash_touch.is_valid():
		var chest: Vector3 = chest_of(fighter)
		for target: Node3D in Melee.find_targets(fighter, chest, 1.2, chest):
			if target not in _dash_hit:
				_dash_hit.append(target)
				_dash_touch.call(target)
	if _dash_time >= _dash_length or fighter.is_knocked_out:
		_dash_length = 0.0
		if _dash_through:
			fighter.collision_mask = 5
		fighter.end_action()
		fighter.velocity = _dash_velocity.normalized() * fighter.move_speed
		if _dash_end.is_valid():
			_dash_end.call()


## Teleports up to `distance` metres (stops before walls). Returns the new spot.
func blink(distance: float, direction: Vector3 = Vector3.ZERO) -> Vector3:
	var dir: Vector3 = direction
	if dir == Vector3.ZERO:
		dir = fighter.input_direction()
	if dir == Vector3.ZERO:
		dir = fighter.aim_direction()
	dir = Vector3(dir.x, 0.0, dir.z).normalized()
	var spot: Vector3 = clear_point(fighter.global_position + Vector3.UP * 1.0, dir, distance) + Vector3.DOWN * 1.0
	fighter.global_position = spot
	fighter.velocity = Vector3.ZERO
	fighter.face(dir)
	return spot


# ---------------------------------------------------------------- shared looks

## A pool of lava that burns (and slows) whoever stands in it. Water puts it out.
## Oruk's Heat Core ignores lava (tag &"lava").
func lava_pool(spot: Vector3, radius: float, seconds: float, damage_per_second: float, slow: float = 1.0, with_light: bool = true) -> DamageZone:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 1.6
	var zone := DamageZone.create(fighter, shape, spot + Vector3.UP * 0.8, fighter)
	zone.damage_per_tick = damage_per_second * 0.5
	zone.tick_interval = 0.5
	zone.lifetime = seconds
	zone.is_burning_ground = true
	zone.tag = &"lava"
	zone.add_to_group(&"lava")
	zone.set_meta(&"radius", radius)
	if slow < 1.0:
		zone.make_effects = func() -> Array: return [Slow.new(fighter, 0.6, slow)]
	var pool := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius * 1.05
	disc.height = 0.05
	disc.radial_segments = 28
	pool.mesh = disc
	var lava := Bolt.lava_material()
	pool.material_override = lava
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.add_child(pool)
	pool.position = Vector3.DOWN * 0.77
	for i in int(radius * 2.0):
		var crust := RockShapes.rock(Vector3(randf_range(0.25, 0.55), 0.1, randf_range(0.25, 0.55)), VfxLook.rock_material(Color(0.25, 0.2, 0.18)))
		zone.add_child(crust)
		var angle: float = randf() * TAU
		crust.position = pool.position + Vector3(sin(angle), 0.03, cos(angle)) * randf_range(0.2, radius * 0.85)
	Vfx.particles(fighter, spot + Vector3.UP * 0.2, Vfx.FIRE, int(8 * radius), 2.0, 0.8, -2.0, 0.12, Vector3.UP, 30.0)
	var fade := zone.create_tween()
	fade.tween_interval(maxf(seconds - 0.6, 0.0))
	fade.tween_property(lava, "emission_energy_multiplier", 0.0, 0.6)
	if with_light:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.45, 0.15)
		light.light_energy = 1.8
		light.omni_range = radius * 2.5
		zone.add_child(light)
		fade.parallel().tween_property(light, "light_energy", 0.0, 0.6)
	return zone


## A glowing ball (charging hands, wisps). Free it yourself.
func glow_ball(parent: Node3D, color: Color, radius: float, light_energy: float = 1.5) -> MeshInstance3D:
	var ball := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	ball.mesh = sphere
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color = Color(color, 0.85)
	ball.material_override = material
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ball)
	if light_energy > 0.0:
		var light := OmniLight3D.new()
		light.light_color = color
		light.light_energy = light_energy
		light.omni_range = radius * 10.0
		ball.add_child(light)
	return ball


## Fades and frees a node made by glow_ball() or similar.
func fade_out(node: Node3D, seconds: float = 0.25) -> void:
	if not is_instance_valid(node):
		return
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector3.ONE * 0.01, seconds)
	tween.tween_callback(node.queue_free)


## Frees `node` after `seconds` (game time).
func free_later(node: Node, seconds: float) -> void:
	get_tree().create_timer(seconds, false).timeout.connect(func() -> void:
		if is_instance_valid(node):
			node.queue_free())


## A glowing ring on the ground (marks, pools, zones).
func ring(spot: Vector3, radius: float, color: Color, seconds: float, alpha: float = 0.5) -> MeshInstance3D:
	return Vfx.ground_circle(fighter, spot + Vector3.UP * 0.04, radius, color, seconds, alpha)


## Is this passive's owner touching the ground?
func on_floor() -> bool:
	return fighter.is_on_floor()


# ---------------------------------------------------------------- passives

## True if `fighter`'s passive is this technique (e.g. &"overcharge").
static func has_passive(who: Node, passive: StringName) -> bool:
	if not (who is Player):
		return false
	var move: Move = (who as Player).get_move(Slot.PASSIVE)
	return move is EnvoyMove and (move as EnvoyMove).technique == passive


## Zarek's Overcharge: lightning on a Soaked or frozen enemy (or one standing
## on ice) also stuns for 0.5 s. Returns the extra effects for a hit.
static func overcharge(who: Node, target: Node3D) -> Array:
	if not has_passive(who, &"overcharge") or not is_instance_valid(target):
		return []
	var wet: bool = false
	if target.get("status_effects"):
		var effects: StatusEffects = target.status_effects
		wet = effects.has(&"soaked") or effects.has(&"freeze")
	if not wet and target is Player:
		wet = (target as Player).is_on_ice()
	if wet:
		Vfx.zap(target, target.global_position + Vector3.UP * 2.0, target.global_position, Vfx.LIGHTNING, 0.05, 0.2, 3)
		return [Stun.new(who as Node3D, 0.5)]
	return []
