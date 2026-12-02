class_name FrozenFloor
extends Area3D
## A patch of ice on the floor. Fighters and dummies standing on it slip
## (less grip, more sliding). It melts after `lifetime` seconds, or straight
## away when fire touches it (FrozenFloor.melt_in_sphere).

const ICE_FLOOR_LAYER: int = 32  ## Physics layer 6 "Ice floor".

var lifetime: float = 8.0

var _age: float = 0.0
var _visual: MeshInstance3D


## Creates a flat ice strip from `a` to `b` on the floor, `width` metres wide.
static func create_strip(near: Node, a: Vector3, b: Vector3, width: float, p_lifetime: float = 8.0) -> FrozenFloor:
	var flat := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var length: float = maxf(flat.length(), 0.5)
	var ice := FrozenFloor.new()
	ice.lifetime = p_lifetime
	ice.collision_layer = ICE_FLOOR_LAYER
	ice.collision_mask = 0
	ice.monitoring = false  # Others look for it; it doesn't need to look for anything.
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, 0.6, length)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	ice.add_child(collision)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, 0.04, length)
	ice._visual = MeshInstance3D.new()
	ice._visual.mesh = mesh
	ice._visual.material_override = Vfx.glow_material(Color(0.62, 0.78, 0.92), 0.75)  # Blue-grey tint.
	ice._visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ice._visual.position = Vector3.UP * -0.27
	ice.add_child(ice._visual)
	near.get_tree().current_scene.add_child(ice)
	ice.global_position = (a + b) * 0.5 + Vector3.UP * 0.3
	if flat.length() > 0.01:
		ice.rotation.y = atan2(flat.x, flat.z)
	return ice


## True if `body` stands on frozen floor.
static func is_on_ice(body: Node3D) -> bool:
	var query := PhysicsPointQueryParameters3D.new()
	query.position = body.global_position + Vector3.UP * 0.1
	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.collision_mask = ICE_FLOOR_LAYER
	return not body.get_world_3d().direct_space_state.intersect_point(query, 1).is_empty()


## Fire melts every patch of frozen floor touching this sphere.
static func melt_in_sphere(near: Node3D, center: Vector3, radius: float) -> void:
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, center)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.collision_mask = ICE_FLOOR_LAYER
	for result: Dictionary in near.get_world_3d().direct_space_state.intersect_shape(query, 16):
		var ice := result.collider as FrozenFloor
		if ice:
			ice.melt()


## Turns back into normal floor (fades out quickly).
func melt() -> void:
	if is_queued_for_deletion() or collision_layer == 0:
		return
	collision_layer = 0  # Not slippery any more, right away.
	var material := _visual.material_override as StandardMaterial3D
	var tween := create_tween()
	tween.tween_property(material, "albedo_color:a", 0.0, 0.3)
	tween.tween_callback(queue_free)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		melt()
