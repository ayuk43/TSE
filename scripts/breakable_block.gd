class_name BreakableBlock
extends StaticBody3D
## A cover block that heavy smashes (Daichi's Mountain Breaker) can break.
## It disappears in a burst of rock, then rebuilds itself after respawn_delay
## seconds. If someone is standing where it would come back, it waits until
## the spot is clear, so nobody gets trapped inside it.
## Used on the low clay blocks in main.tscn (Arena/Cover/Low).

@export var respawn_delay: float = 10.0

var is_broken: bool = false

var _time_broken: float = 0.0


func _ready() -> void:
	add_to_group(&"breakable_blocks")


## Breaks the block (does nothing if it is already broken).
func break_block() -> void:
	if is_broken:
		return
	is_broken = true
	_time_broken = 0.0
	var top: float = _height()
	for child: Node in get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).visible = false
			Vfx.debris(self, (child as MeshInstance3D).global_position, Vfx.EARTH_LIGHT, 10, 0.3, 2.0)
		elif child is CollisionShape3D:
			(child as CollisionShape3D).set_deferred("disabled", true)
	Vfx.burst(self, global_position + Vector3.UP * top * 0.5, 1.2, Vfx.EARTH_LIGHT, 0.3)


func _physics_process(delta: float) -> void:
	if not is_broken:
		return
	_time_broken += delta
	if _time_broken >= respawn_delay and _spot_is_clear():
		_rebuild()


func _rebuild() -> void:
	is_broken = false
	for child: Node in get_children():
		if child is CollisionShape3D:
			(child as CollisionShape3D).set_deferred("disabled", false)
		elif child is MeshInstance3D:
			var mesh := child as MeshInstance3D
			mesh.visible = true
			var full: Vector3 = mesh.scale
			mesh.scale = Vector3(full.x, 0.05, full.z)
			mesh.create_tween().tween_property(mesh, "scale", full, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


## True if no fighter or dummy overlaps any of the block's collision boxes.
func _spot_is_clear() -> bool:
	var space := get_world_3d().direct_space_state
	for child: Node in get_children():
		if child is CollisionShape3D:
			var shape_node := child as CollisionShape3D
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = shape_node.shape
			query.transform = shape_node.global_transform
			query.collision_mask = Melee.TARGET_MASK
			if not space.intersect_shape(query, 1).is_empty():
				return false
	return true


func _height() -> float:
	for child: Node in get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).mesh is BoxMesh:
			return ((child as MeshInstance3D).mesh as BoxMesh).size.y
	return 1.0


## Finds unbroken breakable blocks whose collision touches a sphere.
static func find_in_sphere(near: Node3D, center: Vector3, radius: float) -> Array[BreakableBlock]:
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, center)
	query.collision_mask = Melee.WALL_MASK
	var found: Array[BreakableBlock] = []
	for result: Dictionary in near.get_world_3d().direct_space_state.intersect_shape(query, 32):
		var block := result.collider as BreakableBlock
		if block and not block.is_broken and not block in found:
			found.append(block)
	return found
