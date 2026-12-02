class_name Vfx
## Simple, original visual effects built from Godot's basic shapes: glowing
## bursts, ground circles and columns that fade out by themselves.

const FIRE := Color(1.0, 0.45, 0.1)
const FIRE_LIGHT := Color(1.0, 0.75, 0.3)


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
