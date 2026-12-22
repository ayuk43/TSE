extends ElementMove
## Octopus Form (R, ultimate): you pull the water into a bubble around you and
## eight thick water tentacles grow out of it. They sway and curl, and every
## moment they whip out and slam everyone around you, while you slowly heal.
##
## The tentacles are smooth tubes rebuilt every frame (thick at the bubble,
## thin and curled at the tip), wrapped in the moving-water material.

const ARMS: int = 8
const POINTS: int = 16  ## Points along each tentacle.
const SIDES: int = 10   ## Points around each tentacle.
const BUBBLE_RADIUS: float = 1.15
const BASE_THICKNESS: float = 0.24
const TIP_THICKNESS: float = 0.025

var _active: float = 0.0
var _time: float = 0.0
var _hit_timer: float = 0.0
var _drip_timer: float = 0.0
var _rig: Node3D = null
var _bubble: MeshInstance3D = null
var _tentacles: MeshInstance3D = null
var _mesh: ImmediateMesh = null
var _material: ShaderMaterial = null
var _lash: Array[float] = []          ## Per arm: 1 = just struck, fades to 0.
var _lash_target: Array[Vector3] = []  ## Per arm: where it's striking.
var _grow: float = 0.0                 ## 0..1: tentacles growing out at the start.


func _perform() -> void:
	var b: WaterBalance = nums()
	_active = b.octopus_time
	_time = 0.0
	_hit_timer = 0.3  # First strike once the tentacles have grown.
	_grow = 0.0
	fighter.start_action(b.octopus_time, &"octopus", b.octopus_move_factor)
	_build_rig()
	Vfx.particles(fighter, fighter.global_position + Vector3.UP, Vfx.WATER_LIGHT, 60, 6.0, 0.6, 6.0, 0.1)
	Vfx.sheet(fighter, fighter.global_position + Vector3.UP * 0.6, Vfx.FLIPBOOKS + "splash_white.png", Vector2i(4, 4), 3.0, 0.5, Color(0.75, 0.9, 1.0))
	Vfx.flash(fighter, fighter.global_position + Vector3.UP, Vfx.WATER, 6.0, 10.0, 0.3)


func _build_rig() -> void:
	if is_instance_valid(_rig):
		_rig.queue_free()
	_rig = Node3D.new()
	fighter.add_child(_rig)
	# The water bubble around you.
	_bubble = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = BUBBLE_RADIUS
	ball.height = BUBBLE_RADIUS * 2.0
	ball.radial_segments = 32
	ball.rings = 16
	_bubble.mesh = ball
	_bubble.material_override = VfxLook.water_material(0.28)
	_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rig.add_child(_bubble)
	_bubble.position = Vector3.UP * 1.05
	_bubble.scale = Vector3.ONE * 0.2
	# The tentacles: one mesh drawn in world space, rebuilt each frame.
	_mesh = ImmediateMesh.new()
	_tentacles = MeshInstance3D.new()
	_tentacles.mesh = _mesh
	_tentacles.top_level = true
	_tentacles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material = VfxLook.water_material(0.7, Color(0.2, 0.55, 1.0), 0.15)  # Clear water, little foam.
	_rig.add_child(_tentacles)
	_tentacles.global_transform = Transform3D.IDENTITY
	_lash.clear()
	_lash_target.clear()
	for a in ARMS:
		_lash.append(0.0)
		_lash_target.append(Vector3.ZERO)


func _physics_process(delta: float) -> void:
	if _active <= 0.0:
		return
	var b: WaterBalance = nums()
	_active -= delta
	_time += delta
	if fighter.is_knocked_out or _active <= 0.0:
		_end()
		return
	_grow = minf(_grow + delta * 3.0, 1.0)
	_hit_timer -= delta
	if _hit_timer <= 0.0:
		_hit_timer = b.octopus_hit_interval
		_lash_out(b)
	_drip_timer -= delta
	if _drip_timer <= 0.0:
		_drip_timer = 0.12
		var arm: int = randi() % ARMS
		var tip: Vector3 = _arm_points(arm, b)[POINTS - 1]
		Vfx.particles(fighter, tip, Vfx.WATER_LIGHT, 3, 1.5, 0.5, 9.0, 0.05, Vector3.DOWN, 40.0)
	for a in ARMS:
		_lash[a] = maxf(_lash[a] - delta * 2.5, 0.0)
	# The bubble wobbles like real water.
	var wobble: float = sin(_time * 7.0) * 0.04
	_bubble.scale = Vector3.ONE * _grow * Vector3(1.0 + wobble, 1.0 - wobble, 1.0 + wobble)
	_draw_tentacles(b)


## Every interval: tentacles whip out and slam everyone around, and you heal.
func _lash_out(b: WaterBalance) -> void:
	var center: Vector3 = fighter.global_position + Vector3.UP * 1.0
	var struck: Array[int] = []
	for target: Node3D in Melee.find_targets(fighter, center, b.octopus_radius, center):
		var hit := Hit.new(scaled(b.octopus_damage_per_hit), fighter, Melee.push_away(fighter.global_position, target, 2.0))
		hit.is_secondary = true
		Hit.deliver(target, hit)
		var arm: int = _arm_facing(target.global_position, struck)
		struck.append(arm)
		_strike(arm, target.global_position + Vector3.UP * 0.9)
	# A couple of arms always slam the ground, so it looks alive with no one near.
	for i in 2:
		var arm: int = _arm_facing(fighter.global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), struck)
		struck.append(arm)
		var angle: float = _arm_angle(arm)
		var spot: Vector3 = fighter.global_position + Vector3(sin(angle), 0.0, cos(angle)) * b.octopus_radius * randf_range(0.6, 0.9)
		_strike(arm, spot)
	fighter.heal(b.octopus_heal_per_second * b.octopus_hit_interval)


func _strike(arm: int, at: Vector3) -> void:
	_lash[arm] = 1.0
	_lash_target[arm] = at
	Vfx.sheet(fighter, at, Vfx.FLIPBOOKS + "splash_white.png", Vector2i(4, 4), 1.6, 0.4, Color(0.7, 0.88, 1.0))
	Vfx.particles(fighter, at, Vfx.WATER_LIGHT, 14, 3.5, 0.5, 9.0, 0.07, Vector3.UP, 70.0)


## The free arm pointing most toward `point`.
func _arm_facing(point: Vector3, taken: Array[int]) -> int:
	var to: Vector3 = point - fighter.global_position
	var want: float = atan2(to.x, to.z)
	var best: int = 0
	var best_gap: float = INF
	for a in ARMS:
		if a in taken:
			continue
		var gap: float = absf(angle_difference(_arm_angle(a), want))
		if gap < best_gap:
			best_gap = gap
			best = a
	return best


func _arm_angle(arm: int) -> float:
	return TAU * arm / ARMS + _time * 0.35


## The centre line of one tentacle, from the bubble to the tip.
func _arm_points(arm: int, b: WaterBalance) -> PackedVector3Array:
	var center: Vector3 = fighter.global_position + Vector3.UP * 1.05
	var angle: float = _arm_angle(arm)
	var out := Vector3(sin(angle), 0.0, cos(angle))
	var side: Vector3 = out.cross(Vector3.UP)
	var start: Vector3 = center + out * BUBBLE_RADIUS * 0.85 + Vector3.UP * (sin(arm * 2.1) * 0.25 - 0.1)
	var reach: float = lerpf(0.5, b.octopus_radius * 0.75, _grow)
	var lash: float = ease(_lash[arm], 0.4)
	var points := PackedVector3Array()
	for i in POINTS:
		var t: float = float(i) / (POINTS - 1)
		# Resting pose: arches up and out, then down, the tip curling back up.
		var sway: float = sin(_time * 2.6 + arm * 1.7 - t * 3.0) * 0.45 * t
		var lift: float = sin(_time * 1.9 + arm) * 0.25 * t
		var arch: float = sin(t * PI * 0.9) * 0.9 - t * t * 1.2
		var curl: float = smoothstep(0.7, 1.0, t)
		var rest: Vector3 = start + out * reach * t + side * sway + Vector3.UP * (arch + lift)
		rest += Vector3.UP * curl * 0.45 - out * curl * 0.35 * reach * 0.3
		# Striking: the arm stretches along a curve to the target.
		if lash > 0.0:
			var target: Vector3 = _lash_target[arm]
			var whip: Vector3 = start.lerp(target, t) + Vector3.UP * sin(t * PI) * 1.2 * (1.0 - lash * 0.5)
			rest = rest.lerp(whip, lash)
		points.append(rest)
	return points


## Builds every tentacle as a smooth tube.
func _draw_tentacles(b: WaterBalance) -> void:
	_mesh.clear_surfaces()
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _material)
	for arm in ARMS:
		var points: PackedVector3Array = _arm_points(arm, b)
		var rings: Array = []
		for i in POINTS:
			var t: float = float(i) / (POINTS - 1)
			var along: Vector3 = (points[mini(i + 1, POINTS - 1)] - points[maxi(i - 1, 0)]).normalized()
			var across: Vector3 = along.cross(Vector3.UP)
			if across.length() < 0.01:
				across = along.cross(Vector3.RIGHT)
			across = across.normalized()
			var up: Vector3 = across.cross(along).normalized()
			# Thick at the bubble, thin at the tip, with a slight pulse.
			var thickness: float = lerpf(BASE_THICKNESS, TIP_THICKNESS, pow(t, 0.8)) * (1.0 + sin(_time * 6.0 - t * 8.0) * 0.06)
			var ring: Array = []
			for k in SIDES:
				var turn: float = TAU * k / SIDES
				var normal: Vector3 = across * cos(turn) + up * sin(turn)
				ring.append([points[i] + normal * thickness * _grow, normal])
			rings.append(ring)
		for i in POINTS - 1:
			for k in SIDES:
				var k2: int = (k + 1) % SIDES
				var a: Array = rings[i][k]
				var b2: Array = rings[i][k2]
				var c: Array = rings[i + 1][k]
				var d: Array = rings[i + 1][k2]
				var v0: float = float(i) / (POINTS - 1)
				var v1: float = float(i + 1) / (POINTS - 1)
				_vertex(a, Vector2(float(k) / SIDES, v0))
				_vertex(c, Vector2(float(k) / SIDES, v1))
				_vertex(b2, Vector2(float(k + 1) / SIDES, v0))
				_vertex(b2, Vector2(float(k + 1) / SIDES, v0))
				_vertex(c, Vector2(float(k) / SIDES, v1))
				_vertex(d, Vector2(float(k + 1) / SIDES, v1))
	_mesh.surface_end()


func _vertex(point: Array, uv: Vector2) -> void:
	_mesh.surface_set_normal(point[1])
	_mesh.surface_set_uv(uv)
	_mesh.surface_add_vertex(point[0])


func _end() -> void:
	_active = 0.0
	if is_instance_valid(_rig):
		# The water falls and splashes down.
		Vfx.sheet(fighter, fighter.global_position + Vector3.UP * 0.4, Vfx.FLIPBOOKS + "splash_white.png", Vector2i(4, 4), 3.5, 0.5, Color(0.75, 0.9, 1.0))
		Vfx.particles(fighter, fighter.global_position + Vector3.UP, Vfx.WATER_LIGHT, 50, 5.0, 0.7, 9.0, 0.09)
		_rig.queue_free()
	_rig = null


func status_text() -> String:
	return "Octopus Form %.1fs" % _active if _active > 0.0 else ""
