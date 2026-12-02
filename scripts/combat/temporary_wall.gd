class_name TemporaryWall
extends StaticBody3D
## A solid wall that rises from the floor, blocks movement, attacks and
## projectiles like any wall, then crumbles after `lifetime` seconds.
## Used by Gorran's Bastion Wall.

var lifetime: float = 4.0
var color: Color = Color(0.5, 0.36, 0.22)

var _age: float = 0.0


## Creates a wall of `size` standing on the floor at `base` (its bottom
## centre), facing `facing`.
static func create(near: Node, base: Vector3, facing: Vector3, size: Vector3, p_lifetime: float, p_color: Color) -> TemporaryWall:
	var wall := TemporaryWall.new()
	wall.lifetime = p_lifetime
	wall.color = p_color
	wall.collision_layer = Melee.WALL_MASK  # Same layer as the room: blocks everything walls block.
	wall.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3.UP * size.y * 0.5
	wall.add_child(collision)
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = p_color
	material.roughness = 1.0
	mesh.material = material
	var visual := MeshInstance3D.new()
	visual.name = "Mesh"
	visual.mesh = mesh
	visual.position = Vector3.UP * size.y * 0.5
	wall.add_child(visual)
	near.get_tree().current_scene.add_child(wall)
	wall.global_position = base
	wall.rotation.y = atan2(facing.x, facing.z)
	# Rise out of the ground (the collision is solid straight away).
	visual.scale = Vector3(1.0, 0.05, 1.0)
	visual.position.y = 0.0
	var tween := wall.create_tween().set_parallel(true)
	tween.tween_property(visual, "scale", Vector3.ONE, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(visual, "position:y", size.y * 0.5, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	Vfx.debris(wall, base, p_color, 8, 0.25, 1.5)
	return wall


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		Vfx.debris(self, global_position + Vector3.UP * 0.8, color, 12, 0.35, 2.0)
		queue_free()
