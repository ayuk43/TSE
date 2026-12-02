class_name Vfx
## Simple, original visual effects built from Godot's basic shapes: glowing
## bursts, ground circles and columns that fade out by themselves.

const FIRE := Color(1.0, 0.45, 0.1)
const FIRE_LIGHT := Color(1.0, 0.75, 0.3)
const WATER := Color(0.2, 0.55, 1.0)
const WATER_LIGHT := Color(0.55, 0.8, 1.0)
const ICE := Color(0.72, 0.9, 1.0)
const EARTH := Color(0.55, 0.36, 0.18)
const EARTH_LIGHT := Color(0.85, 0.66, 0.4)


## A see-through, unlit, glowing material.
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


## An expanding, fading ball (explosions, impacts).
static func burst(near: Node, world_position: Vector3, radius: float, color: Color = FIRE, duration: float = 0.35) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var ball := MeshInstance3D.new()
	ball.mesh = mesh
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := glow_material(color, 0.7)
	ball.material_override = material
	ball.scale = Vector3.ONE * 0.2
	_add(near, ball, world_position)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 3.0
	light.omni_range = radius * 2.5
	ball.add_child(light)
	var tween := ball.create_tween().set_parallel(true)
	tween.tween_property(ball, "scale", Vector3.ONE, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(material, "albedo_color:a", 0.0, duration)
	tween.tween_property(light, "light_energy", 0.0, duration)
	tween.chain().tween_callback(ball.queue_free)


## A flat circle on the ground. Returns it so the caller can free it early;
## it frees itself after `duration` (0 = stays until freed).
static func ground_circle(near: Node, world_position: Vector3, radius: float, color: Color = FIRE, duration: float = 0.5, alpha: float = 0.45) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.04
	var disc := MeshInstance3D.new()
	disc.mesh = mesh
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := glow_material(color, alpha)
	disc.material_override = material
	_add(near, disc, world_position + Vector3.UP * 0.03)
	if duration > 0.0:
		var tween := disc.create_tween()
		tween.tween_property(material, "albedo_color:a", alpha * 1.6, duration * 0.8)
		tween.tween_callback(disc.queue_free).set_delay(duration * 0.2)
	return disc


## A rising column of fire that fades (eruptions, pillars).
static func column(near: Node, world_position: Vector3, radius: float, height: float, color: Color = FIRE, duration: float = 0.6) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.6
	mesh.bottom_radius = radius
	mesh.height = height
	var pillar := MeshInstance3D.new()
	pillar.mesh = mesh
	pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := glow_material(color, 0.75)
	pillar.material_override = material
	pillar.scale = Vector3(1.0, 0.1, 1.0)
	_add(near, pillar, world_position + Vector3.UP * height * 0.5)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 4.0
	light.omni_range = radius * 4.0
	pillar.add_child(light)
	var tween := pillar.create_tween().set_parallel(true)
	tween.tween_property(pillar, "scale", Vector3.ONE, duration * 0.3).set_ease(Tween.EASE_OUT)
	tween.tween_property(material, "albedo_color:a", 0.0, duration).set_delay(duration * 0.3)
	tween.tween_property(light, "light_energy", 0.0, duration)
	tween.chain().tween_callback(pillar.queue_free)


## A straight glowing rope from `a` to `b` that fades (water whips, lashes).
static func beam(near: Node, a: Vector3, b: Vector3, thickness: float, color: Color, duration: float = 0.25) -> void:
	var length: float = maxf(a.distance_to(b), 0.05)
	var mesh := CylinderMesh.new()
	mesh.top_radius = thickness
	mesh.bottom_radius = thickness
	mesh.height = length
	var rope := MeshInstance3D.new()
	rope.mesh = mesh
	rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := glow_material(color, 0.8)
	rope.material_override = material
	_add(near, rope, (a + b) * 0.5)
	# Point the cylinder (which runs along Y) from a to b.
	var axis: Vector3 = (b - a).normalized()
	var side: Vector3 = axis.cross(Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	rope.global_basis = Basis(side.normalized(), axis, side.normalized().cross(axis)).orthonormalized()
	var tween := rope.create_tween()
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
	spike.material_override = glow_material(ICE, 0.85)
	_add(near, spike, world_position + Vector3.UP * height * 0.5)
	spike.rotation = Vector3(randf_range(-0.25, 0.25), randf() * TAU, randf_range(-0.25, 0.25))
	spike.scale = Vector3(1.0, 0.05, 1.0)
	var tween := spike.create_tween()
	tween.tween_property(spike, "scale", Vector3.ONE, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_interval(duration)
	tween.tween_callback(func() -> void: debris(spike, spike.global_position, ICE, 4, 0.18, 0.8))
	tween.tween_callback(spike.queue_free)


## A flat glowing strip on the ground from `a` to `b` (fire trails).
static func ground_strip(near: Node, a: Vector3, b: Vector3, width: float, color: Color = FIRE, duration: float = 2.0) -> void:
	var length: float = maxf(a.distance_to(b), 0.1)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, 0.05, length)
	var strip := MeshInstance3D.new()
	strip.mesh = mesh
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := glow_material(color, 0.7)
	strip.material_override = material
	_add(near, strip, (a + b) * 0.5 + Vector3.UP * 0.03)
	var flat: Vector3 = Vector3(b.x - a.x, 0.0, b.z - a.z)
	if flat.length() > 0.01:
		strip.rotation.y = atan2(flat.x, flat.z)
	var tween := strip.create_tween()
	tween.tween_property(material, "albedo_color:a", 0.0, duration).set_ease(Tween.EASE_IN)
	tween.tween_callback(strip.queue_free)


## Chunks of rock flung outward that fall and fade (breaking blocks, smashes).
static func debris(near: Node, world_position: Vector3, color: Color = EARTH, count: int = 8, size: float = 0.25, spread: float = 1.5) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in count:
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE * size * randf_range(0.6, 1.3)
		var chunk := MeshInstance3D.new()
		chunk.mesh = mesh
		chunk.material_override = material
		_add(near, chunk, world_position + Vector3(randf_range(-0.3, 0.3), randf_range(0.0, 0.5), randf_range(-0.3, 0.3)))
		var out := Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)).normalized() * spread * randf_range(0.5, 1.0)
		var peak: Vector3 = chunk.global_position + out * 0.5 + Vector3.UP * randf_range(0.6, 1.4)
		var land: Vector3 = chunk.global_position + out
		land.y = world_position.y
		var tween := chunk.create_tween()
		tween.tween_property(chunk, "global_position", peak, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.parallel().tween_property(chunk, "rotation", Vector3(randf() * 4.0, randf() * 4.0, randf() * 4.0), 0.6)
		tween.tween_property(chunk, "global_position", land, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(chunk, "scale", Vector3.ONE * 0.01, 0.4).set_delay(0.3)
		tween.tween_callback(chunk.queue_free)
