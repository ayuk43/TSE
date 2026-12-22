extends ElementMove
## Water Shield (Q): a bubble of water surrounds you. It stops enemy
## projectiles completely and softens melee hits.

var _active_until: float = -1.0
var _bubble: MeshInstance3D = null


func _cooldown_seconds() -> float:
	return (nums() as WaterBalance).shield_cooldown


func _perform() -> void:
	var b: WaterBalance = nums()
	fighter.start_action(0.3, &"guard", 0.6)
	var sphere := SphereShape3D.new()
	sphere.radius = b.shield_radius
	var zone := DamageZone.create(fighter, sphere, Vector3.UP * 1.0, fighter, fighter)
	zone.blocks_projectiles = true
	zone.lifetime = b.shield_time
	_active_until = _now() + b.shield_time
	_bubble = MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = b.shield_radius
	mesh.height = b.shield_radius * 2.0
	_bubble.mesh = mesh
	_bubble.material_override = VfxLook.water_material(0.25)  # Clear in the middle, bright rim.
	_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fighter.add_child(_bubble)
	_bubble.position = Vector3.UP * 1.0
	_bubble.scale = Vector3.ONE * 0.2
	var tween := _bubble.create_tween()
	tween.tween_property(_bubble, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Vfx.particles(fighter, fighter.global_position + Vector3.UP, Vfx.WATER_LIGHT, 30, 4.0, 0.5, 5.0, 0.08)
	var bubble := _bubble
	while _now() < _active_until and is_instance_valid(bubble):
		bubble.rotation.y += 0.25
		bubble.scale = Vector3.ONE * (1.0 + sin(_now() * 9.0) * 0.03)
		await get_tree().create_timer(0.05, false, true).timeout
	if is_instance_valid(bubble):
		Vfx.particles(fighter, bubble.global_position, Vfx.WATER_LIGHT, 30, 4.0, 0.5, 6.0, 0.08)
		bubble.queue_free()


## Melee hits are softened while the shield is up (projectiles never get through).
func damage_taken_multiplier() -> float:
	return (nums() as WaterBalance).shield_melee_factor if _now() < _active_until else 1.0


func status_text() -> String:
	return "Water Shield" if _now() < _active_until else ""


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
