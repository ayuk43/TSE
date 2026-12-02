class_name Freeze
extends StatusEffect
## Encased in ice: can't move or act until it ends (like Stun), and a block of
## ice is shown around the target.

var _ice: MeshInstance3D = null


func _init(p_source: Node3D = null, p_duration: float = 1.0) -> void:
	id = &"freeze"
	source = p_source
	time_left = p_duration


func prevents_actions() -> bool:
	return true


func speed_factor() -> float:
	return 0.0


func on_added(target: Node) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.3, 2.3, 1.3)
	_ice = MeshInstance3D.new()
	_ice.mesh = mesh
	_ice.material_override = Vfx.glow_material(Vfx.ICE, 0.45)
	_ice.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	target.add_child(_ice)
	_ice.position = Vector3.UP * 1.15


func on_removed(target: Node) -> void:
	if is_instance_valid(_ice):
		Vfx.debris(target, (target as Node3D).global_position + Vector3.UP * 0.8, Vfx.ICE, 8, 0.25, 1.5)
		_ice.queue_free()


func label() -> String:
	return "Frozen"
