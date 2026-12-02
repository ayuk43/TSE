class_name Player
extends CharacterBody3D
## Third-person player: moves relative to the camera, jumps, turns its model
## toward the movement direction, and casts a Fire Bolt with a cooldown.

@export_group("Movement")
@export var move_speed: float = 6.0
## How quickly you reach move_speed on the ground (m/s per second). 45 = ~0.13 s.
@export var acceleration: float = 45.0
## How quickly you stop on the ground when no key is held. 55 = ~0.11 s.
@export var deceleration: float = 55.0
## Acceleration while airborne. Lower = jumps keep their momentum more.
@export var air_control: float = 12.0
@export var jump_velocity: float = 5.5
@export var turn_speed: float = 12.0

@export_group("Camera")
@export var mouse_sensitivity: float = 0.003
@export var min_pitch_degrees: float = -70.0
@export var max_pitch_degrees: float = 20.0

@export_group("Combat")
@export var max_health: float = 100.0
@export var ability_cooldown: float = 1.0
@export var projectile_scene: PackedScene

var health: float
var cooldown_left: float = 0.0  # Seconds until the ability can be used again. The HUD reads this.

@onready var _model: Node3D = $Model
@onready var _camera_pivot: Node3D = $CameraPivot
@onready var _spring_arm: SpringArm3D = $CameraPivot/SpringArm3D


func _ready() -> void:
	health = max_health
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	# Esc frees the mouse so you can click other windows.
	if event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return

	# While the mouse is free, a click just captures it again (no casting).
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if event is InputEventMouseButton and event.is_pressed():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		# Left/right turns the pivot (yaw). Up/down tilts the spring arm (pitch).
		_camera_pivot.rotate_y(-motion.relative.x * mouse_sensitivity)
		_spring_arm.rotation.x = clampf(
			_spring_arm.rotation.x - motion.relative.y * mouse_sensitivity,
			deg_to_rad(min_pitch_degrees),
			deg_to_rad(max_pitch_degrees)
		)
	elif event.is_action_pressed("cast_ability"):
		_try_cast()


func _physics_process(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)

	# Gravity and jumping.
	if not is_on_floor():
		velocity += get_gravity() * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	# WASD input, rotated so "forward" means "the way the camera is facing".
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction: Vector3 = Vector3(input_dir.x, 0.0, input_dir.y).rotated(Vector3.UP, _camera_pivot.rotation.y)

	# Ease the horizontal velocity toward the target instead of snapping to it.
	var target_velocity: Vector3 = direction * move_speed
	var rate: float
	if not is_on_floor():
		rate = air_control
	elif direction != Vector3.ZERO:
		rate = acceleration
	else:
		rate = deceleration
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(target_velocity, rate * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	if direction != Vector3.ZERO:
		_turn_model_toward(direction, delta)

	move_and_slide()


func take_damage(amount: float) -> void:
	# Nothing hurts the player yet, but enemies can call this later.
	health = clampf(health - amount, 0.0, max_health)


## Smoothly turns only the visible model, so the camera does not spin with it.
func _turn_model_toward(direction: Vector3, delta: float) -> void:
	var target_yaw: float = atan2(-direction.x, -direction.z)  # The model faces -Z.
	_model.rotation.y = lerp_angle(_model.rotation.y, target_yaw, turn_speed * delta)


func _try_cast() -> void:
	if cooldown_left > 0.0 or projectile_scene == null:
		return
	cooldown_left = ability_cooldown

	# Fire flat along the camera's forward direction.
	var aim: Vector3 = -_camera_pivot.global_basis.z
	aim.y = 0.0
	aim = aim.normalized()
	_model.rotation.y = atan2(-aim.x, -aim.z)  # Face the target instantly when casting.

	var projectile := projectile_scene.instantiate() as Projectile
	projectile.direction = aim
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = global_position + Vector3.UP * 1.2 + aim * 0.8
