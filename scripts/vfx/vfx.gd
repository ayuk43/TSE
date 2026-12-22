class_name Vfx
## Visual effects that create themselves and fade out: explosions, splashes,
## sparks, smoke, lightning, wind, flames, rocks. They use the downloaded art
## (sprites, sprite sheets, photo textures, FlameFX, wind trails, a rock model)
## through VfxLook; every function picks the right look from the colour you
## pass (Vfx.FIRE looks like fire, Vfx.WATER like water, and so on).

const FIRE := Color(1.0, 0.45, 0.1)
const FIRE_LIGHT := Color(1.0, 0.75, 0.3)
const WATER := Color(0.2, 0.55, 1.0)
const WATER_LIGHT := Color(0.55, 0.8, 1.0)
const ICE := Color(0.72, 0.9, 1.0)
const AIR := Color(0.95, 0.97, 1.0)
const EARTH := Color(0.55, 0.36, 0.18)
const EARTH_LIGHT := Color(0.85, 0.66, 0.4)
const LIGHTNING := Color(0.75, 0.85, 1.0)
const DUST := Color(0.62, 0.52, 0.4)

const SPRITES: String = VfxLook.SPRITES
const FLIPBOOKS: String = VfxLook.FLIPBOOKS


## A see-through, unlit, glowing material (simple shapes: domes, rings).
static func glow_material(color: Color, alpha: float = 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(color, alpha)
	return m


static func _add(near: Node, node: Node3D, world_position: Vector3) -> void:
	near.get_tree().current_scene.add_child(node)
	node.global_position = world_position


static func _light(parent: Node3D, color: Color, energy: float, light_range: float, duration: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	light.shadow_enabled = false
	parent.add_child(light)
	var tween := light.create_tween()
	tween.tween_property(light, "light_energy", 0.0, duration).set_ease(Tween.EASE_IN)


# ---------------------------------------------------------------- particle building blocks

## The shared particle setup: camera-facing sprites that fly out, spin, fade.
static func _emitter(material: StandardMaterial3D, color: Color, amount: int, quad: float, lifetime: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = maxi(amount, 1)
	p.lifetime = lifetime
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * quad
	mesh.material = material
	p.mesh = mesh
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	var fade := Gradient.new()
	fade.set_color(0, Color(color, 1.0))
	fade.set_color(1, Color(color, 0.0))
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static func _start_one_shot(near: Node, p: CPUParticles3D, world_position: Vector3) -> void:
	p.one_shot = true
	_add(near, p, world_position)
	p.emitting = true
	p.finished.connect(p.queue_free)


## Plays a sprite sheet once, as one big camera-facing sprite (explosions, rings).
static func sheet(near: Node, world_position: Vector3, path: String, frames: Vector2i, size: float,
		lifetime: float, color: Color = Color(1, 1, 1), additive: bool = true) -> void:
	var p := _emitter(VfxLook.sprite_material(path, additive, frames), color, 1, size, lifetime)
	p.angle_max = 0.0
	p.angular_velocity_min = 0.0
	p.angular_velocity_max = 0.0
	p.anim_speed_min = 1.0
	p.anim_speed_max = 1.0
	var fade := Gradient.new()  # Stay solid, fade only at the very end.
	fade.offsets = PackedFloat32Array([0.0, 0.8, 1.0])
	fade.colors = PackedColorArray([color, color, Color(color, 0.0)])
	p.color_ramp = fade
	p.explosiveness = 1.0
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 0.0
	p.gravity = Vector3.ZERO
	_start_one_shot(near, p, world_position)


## Soft smoke puffs that drift up and spread (after explosions, dust clouds).
static func smoke(near: Node, world_position: Vector3, color: Color, amount: int = 8, size: float = 1.2, rise: float = 1.2, lifetime: float = 1.4) -> void:
	var p := _emitter(VfxLook.sprite_material(SPRITES + "smoke_0%d.png" % randi_range(1, 9), false), color, amount, size, lifetime)
	p.explosiveness = 0.85
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = size * 0.3
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = rise * 0.4
	p.initial_velocity_max = rise
	p.gravity = Vector3.UP * 0.3
	p.damping_min = 0.8
	p.damping_max = 1.6
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.5))
	grow.add_point(Vector2(1.0, 1.6))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	fade.colors = PackedColorArray([Color(color, 0.0), Color(color, 0.55), Color(color, 0.0)])
	p.color_ramp = fade
	_start_one_shot(near, p, world_position)


# ---------------------------------------------------------------- impacts

## An explosion / impact. Fire = a real fireball with smoke; water = a splash;
## ice = frost sparkles; lightning = electric burst; air = a gust ring;
## earth = a dust cloud.
static func burst(near: Node, world_position: Vector3, radius: float, color: Color = FIRE, duration: float = 0.35) -> void:
	# Only fire, lightning and magic give off light; water, air and dust don't.
	if VfxLook.kind(color) in [&"fire", &"lightning", &"ice", &"other"]:
		var holder := Node3D.new()
		_add(near, holder, world_position)
		_light(holder, color, 4.0, radius * 3.0, maxf(duration, 0.3))
		holder.get_tree().create_timer(maxf(duration, 0.3) + 0.1, false).timeout.connect(holder.queue_free)
	# Sprite-sheet effects only fill part of each frame, hence the big sizes.
	var big: float = radius * 4.5
	match VfxLook.kind(color):
		&"fire":
			sheet(near, world_position, FLIPBOOKS + "volumetric/explosion_fire.png", Vector2i(6, 5), big, maxf(duration * 2.0, 0.8))
			_puffs(near, world_position, radius)
			smoke(near, world_position + Vector3.UP * radius * 0.5, Color(0.3, 0.27, 0.25), 4, radius * 1.3, 1.4, 1.6)
			particles(near, world_position, FIRE_LIGHT, 14, radius * 4.0, 0.5, 3.0, 0.1)
		&"water":
			sheet(near, world_position + Vector3.DOWN * radius * 0.4, FLIPBOOKS + "splash_white.png", Vector2i(4, 4), radius * 3.4, 0.6, Color(0.3, 0.6, 1.0), false)
			sheet(near, world_position, FLIPBOOKS + "particlefx_04.png", Vector2i(8, 8), radius * 3.0, 0.5, Color(0.45, 0.7, 1.0))
			particles(near, world_position, WATER, 26, radius * 4.0, 0.7, 9.0, 0.07)
			smoke(near, world_position, Color(0.7, 0.85, 1.0), 4, radius * 1.1, 0.8, 0.8)
		&"ice":
			sheet(near, world_position, FLIPBOOKS + "particlefx_07.png", Vector2i(8, 8), radius * 3.0, 0.6, Color(0.8, 0.95, 1.0))
			particles(near, world_position, ICE, 16, radius * 3.0, 0.6, 2.0, 0.1)
		&"lightning":
			sheet(near, world_position, FLIPBOOKS + "particlefx_14.png", Vector2i(8, 8), radius * 3.2, 0.5, Color(0.85, 0.92, 1.0))
			particles(near, world_position, LIGHTNING, 12, radius * 4.0, 0.3, 0.0, 0.18)
		&"air":
			sheet(near, world_position, FLIPBOOKS + "volumetric/shockwave_blueish_smoke.png", Vector2i(4, 5), big, 0.55, Color(1, 1, 1, 0.8))
			swirl(near, world_position, radius, color, maxf(duration, 0.4))
		&"dust":
			smoke(near, world_position, DUST, 8, radius * 1.4, 1.2, 1.4)
			debris(near, world_position, EARTH, 5, 0.18, radius)
		_:
			sheet(near, world_position, FLIPBOOKS + "particlefx_01.png", Vector2i(8, 8), radius * 3.0, 0.6, color)


## Bright fire puffs (the explosion atlas) that swell and darken into smoke.
static func _puffs(near: Node, world_position: Vector3, radius: float) -> void:
	var p := _emitter(VfxLook.sprite_material(FLIPBOOKS + "explosion_atlas.png", false, Vector2i(3, 3)), Color.WHITE, 7, radius * 2.2, 0.8)
	p.anim_offset_min = 0.0
	p.anim_offset_max = 1.0
	p.explosiveness = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius * 0.35
	p.spread = 180.0
	p.initial_velocity_min = radius * 0.5
	p.initial_velocity_max = radius * 1.5
	p.damping_min = 3.0
	p.damping_max = 5.0
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.4))
	grow.add_point(Vector2(0.3, 1.0))
	grow.add_point(Vector2(1.0, 1.3))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	fade.colors = PackedColorArray([Color(2.2, 1.8, 1.4, 1.0), Color(1.4, 1.0, 0.7, 0.9), Color(0.3, 0.25, 0.22, 0.0)])
	p.color_ramp = fade
	_start_one_shot(near, p, world_position)


## A ring on the ground (danger zones, landing spots). Returns the fill disc so
## the caller can free it early; it frees itself after `duration` (0 = stays).
static func ground_circle(near: Node, world_position: Vector3, radius: float, color: Color = FIRE, duration: float = 0.5, alpha: float = 0.45) -> MeshInstance3D:
	var fill_mesh := CylinderMesh.new()
	fill_mesh.top_radius = radius
	fill_mesh.bottom_radius = radius
	fill_mesh.height = 0.02
	var disc := MeshInstance3D.new()
	disc.mesh = fill_mesh
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fill := glow_material(color, alpha * 0.45)
	disc.material_override = fill
	_add(near, disc, world_position + Vector3.UP * 0.03)
	# A crisp glowing ring sprite at the edge.
	var ring := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * radius * 2.45
	quad.orientation = PlaneMesh.FACE_Y
	ring.mesh = quad
	var ring_material := StandardMaterial3D.new()
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ring_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring_material.albedo_texture = VfxLook.tex(SPRITES + "circle_02.png")
	ring_material.albedo_color = Color(color, minf(alpha * 2.0, 1.0))
	ring.material_override = ring_material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.add_child(ring)
	ring.position = Vector3.UP * 0.02
	if duration > 0.0:
		var tween := disc.create_tween().set_parallel(true)
		tween.tween_property(fill, "albedo_color:a", alpha * 0.9, duration * 0.8)
		tween.tween_property(ring, "rotation:y", 1.2, duration)
		tween.chain().tween_callback(disc.queue_free).set_delay(duration * 0.2)
	return disc


## A rising column (eruptions, pillars). Fire columns are real flames.
static func column(near: Node, world_position: Vector3, radius: float, height: float, color: Color = FIRE, duration: float = 0.6) -> void:
	if VfxLook.kind(color) == &"fire":
		flames(near, world_position, Vector3(radius * 2.0, height, radius * 2.0), duration)
		particles(near, world_position + Vector3.UP * 0.3, FIRE_LIGHT, 20, height * 2.0, 0.6, -2.0, 0.14, Vector3.UP, 20.0)
		return
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.6
	mesh.bottom_radius = radius
	mesh.height = height
	var pillar := MeshInstance3D.new()
	pillar.mesh = mesh
	pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := glow_material(color, 0.6)
	pillar.material_override = material
	pillar.scale = Vector3(1.0, 0.1, 1.0)
	_add(near, pillar, world_position + Vector3.UP * height * 0.5)
	_light(pillar, color, 4.0, radius * 4.0, duration)
	var tween := pillar.create_tween().set_parallel(true)
	tween.tween_property(pillar, "scale", Vector3.ONE, duration * 0.3).set_ease(Tween.EASE_OUT)
	tween.tween_property(material, "albedo_color:a", 0.0, duration).set_delay(duration * 0.3)
	tween.chain().tween_callback(pillar.queue_free)


## A rope from `a` to `b` that fades: real flowing water for water colours,
## living fire for fire colours, a glow for anything else.
static func beam(near: Node, a: Vector3, b: Vector3, thickness: float, color: Color, duration: float = 0.25) -> void:
	var length: float = maxf(a.distance_to(b), 0.05)
	var mesh := CylinderMesh.new()
	mesh.top_radius = thickness
	mesh.bottom_radius = thickness
	mesh.height = length
	mesh.radial_segments = 10
	mesh.rings = 2
	var rope := MeshInstance3D.new()
	rope.mesh = mesh
	rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(near, rope, (a + b) * 0.5)
	# Point the cylinder (which runs along Y) from a to b.
	var axis: Vector3 = (b - a).normalized()
	var side: Vector3 = axis.cross(Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	rope.global_basis = Basis(side.normalized(), axis, side.normalized().cross(axis)).orthonormalized()
	var tween := rope.create_tween()
	match VfxLook.kind(color):
		&"water":
			var water := VfxLook.water_material(0.8, color)
			rope.material_override = water
			tween.tween_method(func(v: float) -> void: water.set_shader_parameter("opacity", v), 0.85, 0.0, duration)
		&"fire":
			var fire := VfxLook.fire_material(1.0, 1.6)
			rope.material_override = fire
			mesh.top_radius = thickness * 1.6
			mesh.bottom_radius = thickness * 1.6
			tween.tween_method(func(v: float) -> void: fire.set_shader_parameter("opacity", v), 1.0, 0.0, duration)
		_:
			var material := glow_material(color, 0.8)
			rope.material_override = material
			tween.tween_property(material, "albedo_color:a", 0.0, duration)
	tween.tween_callback(rope.queue_free)


## An ice spike that bursts up out of the floor, then shatters after `duration`.
static func ice_spike(near: Node, world_position: Vector3, height: float = 1.3, duration: float = 1.5) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = 0.28
	mesh.height = height
	mesh.radial_segments = 5
	var spike := MeshInstance3D.new()
	spike.mesh = mesh
	spike.material_override = ice_material(0.85)
	_add(near, spike, world_position + Vector3.UP * height * 0.5)
	spike.rotation = Vector3(randf_range(-0.25, 0.25), randf() * TAU, randf_range(-0.25, 0.25))
	spike.scale = Vector3(1.0, 0.05, 1.0)
	particles(near, world_position + Vector3.UP * 0.2, ICE, 6, 2.0, 0.4, 0.0, 0.08)
	var tween := spike.create_tween()
	tween.tween_property(spike, "scale", Vector3.ONE, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_interval(duration)
	tween.tween_callback(func() -> void: debris(spike, spike.global_position, ICE, 4, 0.18, 0.8))
	tween.tween_callback(spike.queue_free)


## A strip on the ground from `a` to `b`. Fire = a burning trail of real flames
## over a scorch mark.
static func ground_strip(near: Node, a: Vector3, b: Vector3, width: float, color: Color = FIRE, duration: float = 2.0) -> void:
	var length: float = maxf(a.distance_to(b), 0.1)
	var quad := QuadMesh.new()
	quad.size = Vector2(width * 1.4, length + width)
	quad.orientation = PlaneMesh.FACE_Y
	var strip := MeshInstance3D.new()
	strip.mesh = quad
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = VfxLook.tex(SPRITES + "scorch_02.png")
	var is_fire: bool = VfxLook.kind(color) == &"fire"
	material.albedo_color = Color(0.05, 0.03, 0.02, 0.85) if is_fire else Color(color, 0.7)
	if not is_fire:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	strip.material_override = material
	_add(near, strip, (a + b) * 0.5 + Vector3.UP * 0.03)
	var flat: Vector3 = Vector3(b.x - a.x, 0.0, b.z - a.z)
	if flat.length() > 0.01:
		strip.rotation.y = atan2(flat.x, flat.z)
	if is_fire:
		var count: int = clampi(int(length / 1.4), 1, 8)
		for i in count:
			var at: Vector3 = a.lerp(b, (i + 0.5) / count)
			flames(near, at, Vector3.ONE * randf_range(0.6, 0.9), duration * randf_range(0.8, 1.0))
	var tween := strip.create_tween()
	tween.tween_property(material, "albedo_color:a", 0.0, duration).set_ease(Tween.EASE_IN)
	tween.tween_callback(strip.queue_free)


## Chunks flung outward that fall and fade. Earth colours throw real rocks.
static func debris(near: Node, world_position: Vector3, color: Color = EARTH, count: int = 8, size: float = 0.25, spread: float = 1.5) -> void:
	var rocky: bool = VfxLook.kind(color) == &"dust"
	var plain: Material = null
	if not rocky:
		if VfxLook.kind(color) == &"ice":
			plain = ice_material(0.85)
		else:
			var m := StandardMaterial3D.new()
			m.albedo_color = color
			plain = m
	for i in count:
		var chunk := MeshInstance3D.new()
		var s: float = size * randf_range(0.6, 1.3)
		if rocky:
			chunk.mesh = VfxLook.rock_mesh()
			chunk.material_override = VfxLook.rock_model_material()
			chunk.scale = Vector3.ONE * s * 0.4  # The model is about 3 m across.
		else:
			var mesh := BoxMesh.new()
			mesh.size = Vector3.ONE * s
			chunk.mesh = mesh
			chunk.material_override = plain
		_add(near, chunk, world_position + Vector3(randf_range(-0.3, 0.3), randf_range(0.0, 0.5), randf_range(-0.3, 0.3)))
		var out := Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)).normalized() * spread * randf_range(0.5, 1.0)
		var peak: Vector3 = chunk.global_position + out * 0.5 + Vector3.UP * randf_range(0.6, 1.4)
		var land: Vector3 = chunk.global_position + out
		land.y = world_position.y
		var tween := chunk.create_tween()
		tween.tween_property(chunk, "global_position", peak, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.parallel().tween_property(chunk, "rotation", Vector3(randf() * 4.0, randf() * 4.0, randf() * 4.0), 0.6)
		tween.tween_property(chunk, "global_position", land, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(chunk, "scale", Vector3.ONE * 0.01, 0.4).set_delay(0.6)
		tween.tween_callback(chunk.queue_free)


# ---------------------------------------------------------------- elemental extras

static var _ice_shader: Shader = null


## The frosty ice look (vfx/ice.gdshader) for ice spikes, frozen targets, slides.
static func ice_material(opacity: float = 0.55) -> ShaderMaterial:
	if _ice_shader == null:
		_ice_shader = load("res://vfx/ice.gdshader") as Shader
	var material := ShaderMaterial.new()
	material.shader = _ice_shader
	material.set_shader_parameter("opacity", opacity)
	return material


## A one-off burst of particles (sparks, splashes, dust...). They fly out from
## `world_position`, fall with `gravity` (0 = float), shrink and fade. The
## sprite matches the colour: flames, droplets, sparkles, smoke, electricity.
static func particles(near: Node, world_position: Vector3, color: Color, amount: int = 24, speed: float = 4.0,
		lifetime: float = 0.6, gravity: float = 0.0, size: float = 0.12, direction: Vector3 = Vector3.UP, spread: float = 180.0) -> void:
	var look: Array = VfxLook.sprite_for(color)
	var additive: bool = look[1]
	var p := _emitter(VfxLook.sprite_material(look[0], additive, look[2]), color * (1.6 if additive else 1.0), amount, size * 3.5, lifetime)
	p.explosiveness = 0.9
	p.direction = direction
	p.spread = spread
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3.DOWN * gravity
	p.damping_min = 1.0
	p.damping_max = 3.0
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.3))
	p.scale_amount_curve = shrink
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	_start_one_shot(near, p, world_position)


## Rising dust and small rocks (earth moves).
static func dust(near: Node, world_position: Vector3, radius: float = 1.5, amount: int = 30) -> void:
	smoke(near, world_position + Vector3.UP * 0.2, DUST, maxi(amount / 4, 4), radius * 1.1, radius * 1.2, 1.3)
	debris(near, world_position, EARTH, maxi(amount / 5, 3), 0.2, radius)


## A bright flash of light that fades fast (lightning, explosions).
static func flash(near: Node, world_position: Vector3, color: Color, energy: float = 12.0, light_range: float = 14.0, duration: float = 0.25) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	_add(near, light, world_position)
	var tween := light.create_tween()
	tween.tween_property(light, "light_energy", 0.0, duration).set_ease(Tween.EASE_IN)
	tween.tween_callback(light.queue_free)


## A lightning bolt from the sky down to `ground`: real lightning sprites, a
## thin hot core, a flash, an electric burst and sparks.
static func lightning(near: Node, ground: Vector3, height: float = 14.0) -> void:
	for i in 2:
		var bolt := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(height * 0.4, height)
		bolt.mesh = quad
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_texture = VfxLook.tex(SPRITES + ("spark_05.png" if i == 0 else "spark_06.png"))
		m.albedo_color = Color(LIGHTNING * 2.2, 1.0) if i == 0 else Color(0.55, 0.7, 1.0, 0.8)
		bolt.material_override = m
		bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_add(near, bolt, ground + Vector3.UP * height * 0.5 + Vector3(randf_range(-0.2, 0.2), 0.0, randf_range(-0.2, 0.2)))
		var tween := bolt.create_tween()
		tween.tween_property(m, "albedo_color:a", 0.0, 0.4 + i * 0.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_EXPO)
		tween.tween_callback(bolt.queue_free)
	# A thin hot core so it also reads from above.
	var points: Array[Vector3] = []
	var steps: int = 7
	for i in steps + 1:
		var t: float = float(i) / steps
		var jitter: Vector3 = Vector3(randf_range(-0.4, 0.4), 0.0, randf_range(-0.4, 0.4)) * (1.0 - absf(t - 0.5) * 1.6)
		points.append(ground + Vector3.UP * height * (1.0 - t) + (jitter if i > 0 and i < steps else Vector3.ZERO))
	for i in steps:
		beam(near, points[i], points[i + 1], 0.05, LIGHTNING, 0.2)
	flash(near, ground + Vector3.UP * 3.0, LIGHTNING, 16.0, 22.0, 0.35)
	burst(near, ground + Vector3.UP * 0.6, 2.4, LIGHTNING, 0.35)
	ground_circle(near, ground, 2.6, LIGHTNING, 0.6, 0.6)
	smoke(near, ground + Vector3.UP * 0.3, Color(0.35, 0.36, 0.4), 6, 2.0, 1.5, 1.6)
	particles(near, ground + Vector3.UP * 0.3, LIGHTNING, 30, 9.0, 0.5, 6.0, 0.08)


## Spinning wind (air moves): swirl sprites turning flat around the spot.
static func swirl(near: Node, world_position: Vector3, radius: float, color: Color = AIR, duration: float = 0.5, height: float = 0.25) -> void:
	for i in 2:
		var ring := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * radius * 2.6
		quad.orientation = PlaneMesh.FACE_Y
		ring.mesh = quad
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_texture = VfxLook.tex(SPRITES + "twirl_0%d.png" % (1 + i))
		m.albedo_color = Color(color, 0.9)
		ring.material_override = m
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.scale = Vector3.ONE * 0.5
		_add(near, ring, world_position + Vector3.UP * (i * height * 0.6))
		var tween := ring.create_tween().set_parallel(true)
		tween.tween_property(ring, "scale", Vector3.ONE * (1.0 + i * 0.15), duration).set_ease(Tween.EASE_OUT)
		tween.tween_property(ring, "rotation:y", (TAU * 1.5) * (1.0 if i == 0 else -1.0), duration)
		tween.tween_property(m, "albedo_color:a", 0.0, duration).set_ease(Tween.EASE_IN)
		tween.chain().tween_callback(ring.queue_free)


## A trail of particles that follows `parent` (projectiles, dashes). Free the
## parent and the trail goes with it.
static func trail(parent: Node3D, color: Color, size: float = 0.12, amount: int = 30, lifetime: float = 0.35, gravity: float = 0.0) -> CPUParticles3D:
	var look: Array = VfxLook.sprite_for(color, true)
	var additive: bool = look[1]
	var p := _emitter(VfxLook.sprite_material(look[0], additive, look[2]), color * (1.5 if additive else 1.0), amount, size * 3.5, lifetime)
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.8
	p.gravity = Vector3.DOWN * gravity
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.15))
	p.scale_amount_curve = shrink
	parent.add_child(p)
	p.emitting = true
	return p


# ---------------------------------------------------------------- flames and wind

## Real burning flames (FlameFX) at a spot for `duration` seconds, then they
## die down. `size` = width and height in metres (about). Returns the fire.
static func flames(near: Node, world_position: Vector3, size: Vector3 = Vector3.ONE, duration: float = 1.5) -> Node3D:
	var fire := _new_flame(size)
	_add(near, fire, world_position)
	if duration > 0.0:
		var tween := fire.create_tween()
		tween.tween_interval(duration)
		tween.tween_callback(func() -> void: fire.set("emitting", false))
		tween.tween_interval(0.7)
		tween.tween_callback(fire.queue_free)
	return fire


## Real flames that stick to `parent` (burning fighters, jets). Free it (or
## call put_out) yourself.
static func flames_on(parent: Node3D, offset: Vector3 = Vector3.ZERO, size: Vector3 = Vector3.ONE) -> Node3D:
	var fire := _new_flame(size)
	parent.add_child(fire)
	fire.position = offset
	return fire


## A FlameFX fire with its own copies of its materials and meshes, so its size
## and its "die down" animation don't change every other fire. (Its shaders
## ignore node scale, so size goes through its flame_scale setting.)
static func _new_flame(size: Vector3) -> Node3D:
	var fire := VfxLook.flame_scene().instantiate() as Node3D
	var particles := fire.get_node("Particles") as GPUParticles3D
	particles.material_override = particles.material_override.duplicate()
	particles.draw_pass_1 = particles.draw_pass_1.duplicate()
	var process := particles.process_material.duplicate() as ParticleProcessMaterial
	process.gravity = Vector3(0.0, 4.0 * size.y, 0.0)
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = size.x * 0.2
	particles.process_material = process
	particles.lifetime = clampf(size.y * 0.9, 0.6, 2.2)  # Longer life = taller flames.
	particles.preprocess = particles.lifetime  # Already burning when it appears.
	var core := fire.get_node("Core") as MeshInstance3D
	core.material_override = core.material_override.duplicate()
	core.mesh = particles.draw_pass_1
	fire.set("flame_scale", Vector2(size.x, size.y) * 1.4)
	fire.set("emission", 2.6)  # Orange, not blown-out white.
	var light := fire.get_node("OmniLight3D") as OmniLight3D
	light.omni_range = 4.0 * maxf(size.x, size.y)
	light.shadow_enabled = false
	fire.rotation.y = randf() * TAU
	return fire


## Lets flames from flames()/flames_on() die down, then removes them.
static func put_out(fire: Node3D) -> void:
	if not is_instance_valid(fire):
		return
	fire.set("emitting", false)
	fire.get_tree().create_timer(0.7, false).timeout.connect(fire.queue_free)


## Curling streaks of wind (the wind-trail shader) around `parent`. They travel
## along `direction` and loop; `radius` is how wide the loops are. Free the
## returned node (or let `duration` > 0 do it).
static func wind_trails(parent: Node3D, count: int = 5, radius: float = 0.8, color: Color = AIR,
		duration: float = 0.0, direction: Vector3 = Vector3.UP, length: float = 3.0) -> Node3D:
	var holder := Node3D.new()
	parent.add_child(holder)
	# The shader moves streaks up the trail mesh's own Y axis by ~12 units, so
	# scale the whole thing down to `length` metres and turn it to `direction`.
	var unit: float = length / 12.0
	holder.scale = Vector3.ONE * unit
	var up: Vector3 = direction.normalized()
	var side: Vector3 = up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	holder.basis = Basis(side, up, side.cross(up)).scaled(Vector3.ONE * unit)
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.0))
	curve.add_point(Vector2(0.5, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	for i in count:
		var tube := TubeTrailMesh.new()
		tube.radius = 0.03 / unit
		tube.radial_steps = 4
		tube.sections = 6
		tube.section_length = 1.0 / 6.0
		tube.cap_top = false
		tube.cap_bottom = false
		tube.curve = curve
		tube.material = VfxLook.wind_material(Color(color, 0.75), radius / unit * 0.5)
		tube.custom_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 40, 40))
		var streak := MeshInstance3D.new()
		streak.mesh = tube
		streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(streak)
		var angle: float = TAU * i / count
		streak.position = Vector3(cos(angle), randf_range(-1.0, 1.0), sin(angle)) * radius / unit * 0.6
		streak.set_instance_shader_parameter("extra_offset_time", randf() * 12.0)
		streak.set_instance_shader_parameter("extra_loop_radius", randf_range(-0.3, 0.3) * radius / unit)
	if duration > 0.0:
		holder.get_tree().create_timer(duration, false).timeout.connect(holder.queue_free)
	return holder


# ---------------------------------------------------------------- realistic fire

## Hot fire colours, from white-hot to dying red, as a fade over a particle's
## life. `heat` > 1 makes the start glow (bloom). Alpha follows `alpha`.
static func _fire_ramp(heat: float, alpha: float = 1.0) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.08, 0.3, 0.6, 0.85, 1.0])
	g.colors = PackedColorArray([
		Color(1.0 * heat, 0.82 * heat, 0.45 * heat, 0.0),
		Color(1.0 * heat, 0.7 * heat, 0.28 * heat, alpha),
		Color(1.0 * heat, 0.42 * heat, 0.08 * heat, alpha),
		Color(0.85 * heat, 0.22 * heat, 0.03 * heat, alpha * 0.8),
		Color(0.35, 0.07, 0.02, alpha * 0.35),
		Color(0.1, 0.04, 0.02, 0.0),
	])
	return g


## Grey-brown smoke that thickens, then thins out.
static func _smoke_ramp(alpha: float) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.55, 1.0])
	g.colors = PackedColorArray([Color(0.62, 0.55, 0.5, 0.0), Color(0.66, 0.6, 0.56, alpha * 0.6), Color(0.74, 0.72, 0.7, alpha), Color(0.8, 0.8, 0.8, 0.0)])
	return g


## For film strips that already have fire colours: just fade in and out,
## a little brighter than the picture so it glows.
static func _film_ramp(heat: float, alpha: float = 1.0) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.1, 0.7, 1.0])
	var c := Color(heat, heat * 0.8, heat * 0.66)  # Pulls the yellow toward orange.
	g.colors = PackedColorArray([Color(c, 0.0), Color(c, alpha), Color(c, alpha), Color(c, 0.0)])
	return g


const FLAME_FILM: String = FLIPBOOKS + "volumetric/flame_fire.png"
const BLAST_FILM: String = FLIPBOOKS + "volumetric/explosion_fire.png"
const FILM_FRAMES: Vector2i = Vector2i(6, 5)


static func _curve(points: Array) -> Curve:
	var c := Curve.new()
	for p: Vector2 in points:
		c.add_point(p)
	return c


## One layer of a fire effect. Particles are left in the world (local_coords
## off), so a moving fire leaves a trail behind it. Size numbers are stored so
## fireball_size() can grow it.
## `texture` is a sprite name, or a full path to a film strip with `frames`
## (then each particle plays it once over its life).
static func _fire_layer(holder: Node3D, texture: String, additive: bool, ramp: Gradient, amount: int, lifetime: float,
		quad: float, emit_radius: float, speed: Vector2, rise: float, spread: float = 180.0, direction: Vector3 = Vector3.UP,
		frames: Vector2i = Vector2i.ONE) -> CPUParticles3D:
	var path: String = texture if texture.begins_with("res://") else SPRITES + texture
	var p := _emitter(VfxLook.sprite_material(path, additive, frames), Color.WHITE, amount, quad, lifetime)
	if frames != Vector2i.ONE:
		p.anim_speed_min = 1.0
		p.anim_speed_max = 1.0
		# Rendered flames stand upright (or hang down, for jets): only a little tilt.
		var tilt: float = 180.0 if direction.y < -0.5 else 0.0
		p.angle_min = tilt - 15.0
		p.angle_max = tilt + 15.0
		p.angular_velocity_min = -20.0
		p.angular_velocity_max = 20.0
	p.color_ramp = ramp
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = maxf(emit_radius, 0.001)
	p.direction = direction
	p.spread = spread
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.gravity = Vector3.UP * rise
	p.damping_min = 0.5
	p.damping_max = 2.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	p.angular_velocity_min = -150.0
	p.angular_velocity_max = 150.0
	p.set_meta(&"base", [quad, emit_radius, speed, rise])
	# Draw order: smoke at the back, solid flames over it, glowing layers on top.
	p.sorting_offset = 0.0 if texture.contains("smoke") else (1.0 if not additive else 2.0)
	holder.add_child(p)
	p.emitting = true
	return p


## A real-looking ball of fire: a white-hot core inside rolling orange flames,
## flame tongues, dark smoke and embers, and a flickering light. A flying one
## leaves a trail of fire and smoke. `radius` in metres. It dies with `parent`.
## `smoke` = false for one held in place (its smoke would pile up into a cloud).
static func fireball(parent: Node3D, radius: float, smoke: bool = true) -> Node3D:
	var ball := Node3D.new()
	ball.name = "Fireball"
	parent.add_child(ball)
	# Built for a 1 m ball, then sized by fireball_size().
	if smoke:
		var puffs := _fire_layer(ball, "smoke_07.png", false, _smoke_ramp(0.22), 16, 1.0, 1.7, 0.45, Vector2(0.1, 0.4), 1.2)
		puffs.scale_amount_curve = _curve([Vector2(0.0, 0.5), Vector2(1.0, 1.8)])
	# The trail: flames torn off the ball, shrinking behind it.
	var roil := _fire_layer(ball, BLAST_FILM, false, _film_ramp(1.0), 90, 0.32, 1.5, 0.3, Vector2(0.1, 0.4), 1.5, 180.0, Vector3.UP, FILM_FRAMES)
	roil.angle_min = 0.0
	roil.angle_max = 360.0  # Tumbling, not standing up.
	roil.scale_amount_curve = _curve([Vector2(0.0, 1.0), Vector2(1.0, 0.3)])
	# The ball itself: rolling, boiling fire that stays with it.
	var body := _fire_layer(ball, BLAST_FILM, false, _film_ramp(1.05), 26, 0.5, 2.0, 0.2, Vector2(0.0, 0.15), 0.3, 180.0, Vector3.UP, FILM_FRAMES)
	body.local_coords = true
	body.angle_min = 0.0
	body.angle_max = 360.0  # Boils in every direction.
	body.scale_amount_curve = _curve([Vector2(0.0, 0.8), Vector2(1.0, 1.1)])
	var tongues := _fire_layer(ball, FLAME_FILM, false, _film_ramp(1.05), 20, 0.45, 1.4, 0.35, Vector2(0.1, 0.3), 0.8, 180.0, Vector3.UP, FILM_FRAMES)
	tongues.local_coords = true
	var licks := _fire_layer(ball, "flame_02.png", true, _fire_ramp(1.1, 0.5), 30, 0.4, 1.5, 0.5, Vector2(0.6, 1.6), 3.5)
	licks.scale_amount_curve = _curve([Vector2(0.0, 0.4), Vector2(0.4, 1.0), Vector2(1.0, 0.2)])
	var core := _fire_layer(ball, "fire_01.png", true, _fire_ramp(1.4, 0.7), 12, 0.25, 0.8, 0.1, Vector2(0.0, 0.2), 0.0)
	core.local_coords = true  # The hot centre stays inside the ball.
	var embers := _fire_layer(ball, "spark_05.png", true, _fire_ramp(3.0, 1.0), 14, 0.7, 0.12, 0.6, Vector2(1.0, 2.5), 1.5)
	embers.scale_amount_curve = _curve([Vector2(0.0, 1.0), Vector2(1.0, 0.2)])
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.22)
	light.shadow_enabled = false
	light.set_meta(&"base", [radius])
	ball.add_child(light)
	var flicker := light.create_tween().set_loops()
	flicker.tween_property(light, "light_energy", 3.6, 0.07)
	flicker.tween_property(light, "light_energy", 2.6, 0.09)
	flicker.tween_property(light, "light_energy", 3.2, 0.06)
	fireball_size(ball, radius)
	return ball


## Grows or shrinks a fireball() (radius in metres). Tween it with tween_method.
static func fireball_size(ball: Node3D, radius: float) -> void:
	if not is_instance_valid(ball):
		return
	for child in ball.get_children():
		if child is CPUParticles3D:
			var p := child as CPUParticles3D
			var base: Array = p.get_meta(&"base")
			(p.mesh as QuadMesh).size = Vector2.ONE * base[0] * radius
			p.emission_sphere_radius = maxf(base[1] * radius, 0.001)
			p.initial_velocity_min = base[2].x * radius
			p.initial_velocity_max = base[2].y * radius
			p.gravity = Vector3.UP * base[3] * radius
		elif child is OmniLight3D:
			(child as OmniLight3D).omni_range = maxf(radius * 9.0, 1.0)


## Rocket-like fire jets blasting down out of the fighter's feet (Jet Dash):
## a white-hot core and roaring orange flame. (No smoke: it piles up at the
## feet into a dark cloud.) Stop it with stop_fire().
static func fire_jets(fighter: Node3D) -> Node3D:
	var holder := Node3D.new()
	holder.name = "FireJets"
	fighter.add_child(holder)
	var skeleton: Skeleton3D = null
	var found := fighter.find_children("*", "Skeleton3D", true, false)
	if not found.is_empty():
		skeleton = found[0] as Skeleton3D
	for side: String in ["Left", "Right"]:
		var point := FollowPoint.new()
		var bone: int = -1
		if skeleton != null:
			for bone_name: String in ["mixamorig_%sToeBase" % side, "mixamorig_%sFoot" % side, "%sFoot" % side]:
				bone = skeleton.find_bone(bone_name)
				if bone >= 0:
					break
		if bone >= 0:
			point.skeleton = skeleton
			point.bone = bone
			point.offset = Vector3.DOWN * 0.05
		else:  # No skeleton: a jet each side of the fighter's feet.
			point.target = fighter
			point.offset = Vector3(0.12 if side == "Right" else -0.12, 0.1, 0.0)
		holder.add_child(point)
		# The white-hot nozzle flame, hanging straight down from the foot.
		var nozzle := _fire_layer(point, "muzzle_01.png", true, _fire_ramp(1.2, 0.8), 6, 0.09, 1.0, 0.0, Vector2.ZERO, 0.0)
		nozzle.local_coords = true
		nozzle.angle_min = 180.0
		nozzle.angle_max = 180.0
		nozzle.angular_velocity_min = 0.0
		nozzle.angular_velocity_max = 0.0
		nozzle.scale_amount_min = 0.8
		nozzle.scale_amount_max = 1.15
		var shape := nozzle.mesh as QuadMesh
		shape.size = Vector2(0.32, 0.9)
		shape.center_offset = Vector3(0.0, 0.45, 0.0)  # Turned upside down, so its base sits at the foot.
		var flame := _fire_layer(point, FLAME_FILM, false, _film_ramp(1.0), 40, 0.35, 0.55, 0.04, Vector2(5.0, 7.0), 2.0, 6.0, Vector3.DOWN, FILM_FRAMES)
		flame.scale_amount_curve = _curve([Vector2(0.0, 0.5), Vector2(0.5, 1.1), Vector2(1.0, 1.4)])
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.55, 0.22)
		light.light_energy = 2.2
		light.omni_range = 3.5
		light.shadow_enabled = false
		point.add_child(light)
		light.position = Vector3.DOWN * 0.3
	return holder


## Lets a fireball() or fire_jets() burn out (flames already in the air finish
## their life), then removes it.
static func stop_fire(fire: Node3D) -> void:
	if not is_instance_valid(fire):
		return
	for node in fire.find_children("*", "", true, false):
		if node is CPUParticles3D:
			(node as CPUParticles3D).emitting = false
		elif node is OmniLight3D:
			node.create_tween().tween_property(node, "light_energy", 0.0, 0.3)
	fire.get_tree().create_timer(1.2, false).timeout.connect(fire.queue_free)


## Before `node` is freed: its trail particles (ones left in the world) are
## moved out into the scene to finish fading, then removed.
static func leave_trails(node: Node3D) -> void:
	var scene := node.get_tree().current_scene
	for child in node.find_children("*", "CPUParticles3D", true, false):
		var p := child as CPUParticles3D
		if p.local_coords or not p.emitting:
			continue
		p.reparent(scene, true)
		p.emitting = false
		p.get_tree().create_timer(p.lifetime + 0.1, false).timeout.connect(p.queue_free)


## A rough spike of rock that bursts out of the ground at `spot`, leaning
## along `lean`, stays a moment and sinks back (earthquakes, stomps).
static func rock_spike(near: Node, spot: Vector3, height: float = 1.0, lean: Vector3 = Vector3.ZERO, stay: float = 0.9) -> void:
	var spike := RockShapes.rock(Vector3(height * randf_range(0.5, 0.75), height * 1.4, height * randf_range(0.5, 0.75)), null, 0.8)
	spike.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_add(near, spike, spot + Vector3.DOWN * height)
	if lean != Vector3.ZERO:
		var axis: Vector3 = Vector3.UP.cross(lean.normalized())
		if axis.length() > 0.01:
			spike.rotate(axis.normalized(), randf_range(0.2, 0.45))
	var tween := spike.create_tween()
	tween.tween_property(spike, "global_position:y", spot.y + height * 0.3, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_interval(stay)
	tween.tween_property(spike, "global_position:y", spot.y - height, 0.5).set_ease(Tween.EASE_IN)
	tween.tween_callback(spike.queue_free)


## A roaring stream of real flame shooting along the holder's forward (-Z)
## axis, like a flamethrower. Parent it, turn it, and stop_fire() it.
static func fire_stream(parent: Node3D, reach: float = 6.0) -> Node3D:
	var holder := Node3D.new()
	holder.name = "FireStream"
	parent.add_child(holder)
	var speed: float = reach / 0.45
	var core := _fire_layer(holder, "fire_01.png", true, _fire_ramp(1.6, 0.9), 40, 0.25, 0.35, 0.05, Vector2(speed * 0.8, speed), 0.0, 4.0, Vector3.FORWARD)
	core.scale_amount_curve = _curve([Vector2(0.0, 0.4), Vector2(1.0, 2.2)])
	var flame := _fire_layer(holder, FLAME_FILM, false, _film_ramp(1.05), 70, 0.45, 0.6, 0.08, Vector2(speed * 0.7, speed), 1.5, 7.0, Vector3.FORWARD, FILM_FRAMES)
	flame.angle_min = 0.0
	flame.angle_max = 360.0
	flame.scale_amount_curve = _curve([Vector2(0.0, 0.3), Vector2(0.5, 1.6), Vector2(1.0, 2.6)])
	var roll := _fire_layer(holder, BLAST_FILM, false, _film_ramp(1.0), 30, 0.5, 0.8, 0.1, Vector2(speed * 0.6, speed * 0.9), 2.0, 9.0, Vector3.FORWARD, FILM_FRAMES)
	roll.angle_min = 0.0
	roll.angle_max = 360.0
	roll.scale_amount_curve = _curve([Vector2(0.0, 0.3), Vector2(1.0, 2.4)])
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.22)
	light.light_energy = 3.0
	light.omni_range = reach
	light.shadow_enabled = false
	holder.add_child(light)
	light.position = Vector3.FORWARD * reach * 0.4
	return holder


# ---------------------------------------------------------------- lightning

## A jagged electric arc from a to b (lightning, sparks). `branches` = little
## side forks. Bright and gone in `duration` seconds.
static func zap(near: Node, a: Vector3, b: Vector3, color: Color = LIGHTNING, thickness: float = 0.05,
		duration: float = 0.15, branches: int = 2) -> void:
	if not near.is_inside_tree():
		return
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color = Color(color.r * 1.6, color.g * 1.6, color.b * 1.8, 1.0)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var holder := Node3D.new()
	near.get_tree().current_scene.add_child(holder)
	var halo := _halo(material)
	var points: Array[Vector3] = _jagged(a, b, 0.12)
	for i in points.size() - 1:
		_bar(holder, points[i], points[i + 1], thickness, material)
		_bar(holder, points[i], points[i + 1], thickness * 3.0, halo)
	for i in branches:
		var from: Vector3 = points[randi_range(1, points.size() - 2)] if points.size() > 2 else a
		var out: Vector3 = from + Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)) * a.distance_to(b) * 0.2
		var fork: Array[Vector3] = _jagged(from, out, 0.1, 3)
		for j in fork.size() - 1:
			_bar(holder, fork[j], fork[j + 1], thickness * 0.6, material)
	var tween := holder.create_tween()
	tween.tween_property(material, "albedo_color:a", 0.0, duration).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(halo, "albedo_color:a", 0.0, duration)
	tween.tween_callback(holder.queue_free)


static func _jagged(a: Vector3, b: Vector3, roughness: float, steps: int = -1) -> Array[Vector3]:
	var length: float = a.distance_to(b)
	var count: int = steps if steps > 0 else clampi(int(length / 0.45), 3, 18)
	var axis: Vector3 = (b - a).normalized() if length > 0.001 else Vector3.UP
	var side: Vector3 = axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var up: Vector3 = side.cross(axis).normalized()
	var points: Array[Vector3] = [a]
	for i in range(1, count):
		var k: float = float(i) / count
		var wiggle: float = length * roughness * sin(k * PI)
		points.append(a.lerp(b, k) + side * randf_range(-wiggle, wiggle) + up * randf_range(-wiggle, wiggle))
	points.append(b)
	return points


static func _halo(core: StandardMaterial3D) -> StandardMaterial3D:
	var halo: StandardMaterial3D = core.duplicate()
	halo.albedo_color = Color(core.albedo_color.r * 0.35, core.albedo_color.g * 0.4, core.albedo_color.b * 0.6, 0.35)
	return halo


static func _bar(holder: Node3D, a: Vector3, b: Vector3, thickness: float, material: Material) -> void:
	var length: float = a.distance_to(b)
	if length < 0.001:
		return
	var box := BoxMesh.new()
	box.size = Vector3(thickness, length, thickness)
	var bar := MeshInstance3D.new()
	bar.mesh = box
	bar.material_override = material
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(bar)
	var axis: Vector3 = (b - a) / length
	var side: Vector3 = axis.cross(Vector3.UP if absf(axis.y) < 0.95 else Vector3.RIGHT).normalized()
	bar.global_transform = Transform3D(Basis(side, axis, side.cross(axis)), (a + b) * 0.5)
