extends StaticBody3D
## A training dummy. Flashes red and wobbles when hit, falls over at 0 health,
## then stands back up with full health after a short delay.

@export var max_health: float = 100.0
@export var respawn_delay: float = 2.0
@export var base_color: Color = Color(0.85, 0.7, 0.45)
@export var hit_color: Color = Color(1.0, 0.15, 0.15)

var health: float

var _material: StandardMaterial3D
var _motion_tween: Tween
var _is_down: bool = false

@onready var _model: Node3D = $Model
@onready var _label: Label3D = $HealthLabel
@onready var _collision: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	health = max_health
	# Each dummy gets its own material, so flashing one doesn't flash them all.
	_material = StandardMaterial3D.new()
	_material.albedo_color = base_color
	for mesh: MeshInstance3D in [$Model/Body, $Model/Head]:
		mesh.material_override = _material
	_update_label()


func take_damage(amount: float) -> void:
	if _is_down:
		return
	health = maxf(health - amount, 0.0)
	_update_label()
	_flash()
	if health <= 0.0:
		_knock_down()
	else:
		_wobble()


func _flash() -> void:
	_material.albedo_color = hit_color
	create_tween().tween_property(_material, "albedo_color", base_color, 0.3)


func _wobble() -> void:
	_restart_motion_tween()
	_motion_tween.tween_property(_model, "rotation:x", deg_to_rad(-15.0), 0.06)
	_motion_tween.tween_property(_model, "rotation:x", 0.0, 0.5) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _knock_down() -> void:
	_is_down = true
	_label.text = "Defeated!"
	# Let shots pass through while lying down. "Deferred" waits until the
	# physics step is finished, because changing collision mid-hit is an error.
	_collision.set_deferred("disabled", true)
	_restart_motion_tween()
	_motion_tween.tween_property(_model, "rotation:x", deg_to_rad(-85.0), 0.4) \
		.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_motion_tween.tween_interval(respawn_delay)
	_motion_tween.tween_property(_model, "rotation:x", 0.0, 0.5) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_motion_tween.tween_callback(_reset)


func _reset() -> void:
	health = max_health
	_is_down = false
	_collision.set_deferred("disabled", false)
	_update_label()


func _restart_motion_tween() -> void:
	if _motion_tween:
		_motion_tween.kill()  # Stop any older animation so two don't fight.
	_motion_tween = create_tween()


func _update_label() -> void:
	_label.text = "%d / %d" % [ceili(health), ceili(max_health)]
