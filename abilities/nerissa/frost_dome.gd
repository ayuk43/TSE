extends Move
## Nerissa's Skill 3 (R): a see-through ice dome around her for 2 s. Attacks
## from outside it are blocked, and she heals 12% of her max health while inside.
## She holds still while the dome is up.

@export var duration: float = 2.0
@export var radius: float = 2.4
@export var heal_fraction: float = 0.12  ## Of max health, over the whole duration.
@export var heal_ticks: int = 4

var _time_left: float = 0.0
var _center: Vector3
var _dome: Node3D
var _shield: DamageZone
var _next_tick: float = 0.0


func _perform() -> void:
	fighter.start_action(duration, &"guard", 0.0)
	_center = fighter.global_position
	_time_left = duration
	_next_tick = duration / heal_ticks
	# Stops enemy projectiles (the same kind of shield as Blazing Guard).
	var shape := SphereShape3D.new()
	shape.radius = radius
	_shield = DamageZone.create(fighter, shape, _center + Vector3.UP * 0.6, fighter)
	_shield.lifetime = duration
	_shield.blocks_projectiles = true
	# The dome you see.
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.is_hemisphere = true
	var dome := MeshInstance3D.new()
	dome.mesh = mesh
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.material_override = Vfx.glow_material(Vfx.ICE, 0.35)
	get_tree().current_scene.add_child(dome)
	dome.global_position = _center
	dome.scale = Vector3.ONE * 0.1
	dome.create_tween().tween_property(dome, "scale", Vector3.ONE, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_dome = dome


func is_active() -> bool:
	return _time_left > 0.0


## Called by the Player for every incoming hit: blocks hits from outside the dome.
func blocks_hit(hit: Hit) -> bool:
	if not is_active() or not is_instance_valid(hit.attacker):
		return false
	return hit.attacker.global_position.distance_to(_center) > radius


func hud_status() -> String:
	return "Active" if is_active() else super()


func status_text() -> String:
	return "%s: attacks from outside blocked" % move_name if is_active() else ""


func _physics_process(delta: float) -> void:
	if _time_left <= 0.0:
		return
	_time_left -= delta
	# Heal in a few equal ticks so the green numbers are readable.
	var elapsed: float = duration - _time_left
	if elapsed >= _next_tick - 0.001:
		_next_tick += duration / heal_ticks
		fighter.heal(fighter.health.max_health * heal_fraction / heal_ticks)
	if _time_left <= 0.0:
		_time_left = 0.0
		if is_instance_valid(_dome):
			Vfx.debris(_dome, _center + Vector3.UP * 1.0, Vfx.ICE, 12, 0.3, radius)
			_dome.queue_free()
