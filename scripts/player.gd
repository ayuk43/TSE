class_name Player
extends CharacterBody3D
## Third-person fighter: moves relative to the camera, jumps, turns its model
## toward the movement direction, punches with a three-hit combo (left click)
## and casts a Fire Bolt (Q).
##
## Health, energy, cooldowns and combo timing live in child nodes
## (Health, Energy, Cooldowns, BasicCombo). The fighter's numbers come from
## `stats` (a file in data/fighters/).

@export var stats: FighterStats

@export_group("Movement")
## Replaced by stats.move_speed when the game starts (if stats is set).
@export var move_speed: float = 6.0
## How quickly you reach move_speed on the ground (m/s per second). 45 = ~0.13 s.
@export var acceleration: float = 45.0
## How quickly you stop on the ground when no key is held. 55 = ~0.11 s.
@export var deceleration: float = 55.0
## Acceleration while airborne. Lower = jumps keep their momentum more.
@export var air_control: float = 12.0
@export var jump_velocity: float = 5.5
@export var turn_speed: float = 12.0
## Movement speed while swinging, as a fraction of move_speed.
@export var attack_move_factor: float = 0.35

@export_group("Camera")
@export var mouse_sensitivity: float = 0.003
@export var min_pitch_degrees: float = -70.0
@export var max_pitch_degrees: float = 20.0

@export_group("Fire Bolt (Q) - placeholder until Stage 4")
@export var fire_bolt_cooldown: float = 1.0
@export var projectile_scene: PackedScene

@onready var health: Health = $Health
@onready var energy: Energy = $Energy
@onready var cooldowns: Cooldowns = $Cooldowns
@onready var combo: BasicCombo = $BasicCombo
@onready var _model: Node3D = $Model
@onready var _look: CharacterLook = $Model/Look
@onready var _camera_pivot: Node3D = $CameraPivot
@onready var _spring_arm: SpringArm3D = $CameraPivot/SpringArm3D


func _ready() -> void:
	if stats == null:
		stats = FighterStats.new()  # Safe defaults if no data file is assigned.
	health.set_max(stats.max_health)
	move_speed = stats.move_speed
	_look.element = stats.element
	combo.swing_started.connect(_on_swing_started)
	combo.hit_frame.connect(_on_combo_hit)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	# Esc frees the mouse so you can click other windows.
	if event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return

	# While the mouse is free, a click just captures it again (no attack).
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
	elif event.is_action_pressed("basic_attack"):
		combo.press()
	elif event.is_action_pressed("skill_1"):
		_try_fire_bolt()
	# heavy_attack, skill_2, skill_3, movement_skill and ultimate are mapped in
	# the Input Map but get their moves in Stage 4 and later.


func _physics_process(delta: float) -> void:
	# Gravity and jumping.
	if not is_on_floor():
		velocity += get_gravity() * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	# WASD input, rotated so "forward" means "the way the camera is facing".
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction: Vector3 = Vector3(input_dir.x, 0.0, input_dir.y).rotated(Vector3.UP, _camera_pivot.rotation.y)

	# Ease the horizontal velocity toward the target instead of snapping to it.
	var speed: float = move_speed * (attack_move_factor if combo.is_swinging() else 1.0)
	var target_velocity: Vector3 = direction * speed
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

	# While swinging, keep facing the attack direction instead of the movement.
	if direction != Vector3.ZERO and not combo.is_swinging():
		_turn_model_toward(direction, delta)

	move_and_slide()


## Called by attacks that hit this fighter. Returns the damage actually taken.
func receive_hit(hit: Hit) -> float:
	var taken: float = health.take_damage(hit.damage)
	energy.add(taken * stats.energy_per_damage_taken)
	velocity += hit.knockback
	DamageNumber.spawn(self, global_position + Vector3.UP * 1.6, taken, DamageNumber.PLAYER_HURT_COLOR, hit.is_finisher)
	# Nothing knocks the player out yet: the match/respawn flow comes in Stage 9.
	return taken


## Kept so older code and tests can still call take_damage(amount).
func take_damage(amount: float) -> void:
	receive_hit(Hit.new(amount))


## Called (through Hit.deliver) whenever one of our attacks deals damage.
func on_hit_landed(damage_dealt: float) -> void:
	energy.add(damage_dealt * stats.energy_per_damage_dealt)


## Flat direction the camera is looking (attacks go this way).
func aim_direction() -> Vector3:
	var aim: Vector3 = -_camera_pivot.global_basis.z
	aim.y = 0.0
	return aim.normalized()


func _face(direction: Vector3) -> void:
	_model.rotation.y = atan2(-direction.x, -direction.z)  # The model faces -Z.


## Smoothly turns only the visible model, so the camera does not spin with it.
func _turn_model_toward(direction: Vector3, delta: float) -> void:
	var target_yaw: float = atan2(-direction.x, -direction.z)
	_model.rotation.y = lerp_angle(_model.rotation.y, target_yaw, turn_speed * delta)


func _on_swing_started(_index: int) -> void:
	_face(aim_direction())  # Snap to face where the camera looks, like casting.


func _on_combo_hit(index: int) -> void:
	Melee.strike(self, aim_direction(), stats.combo_reach, stats.combo_radius,
		stats.combo_damage[index], stats.combo_knockback[index], index == 2)


func _try_fire_bolt() -> void:
	if not cooldowns.is_ready(&"skill_1") or projectile_scene == null:
		return
	cooldowns.start(&"skill_1", fire_bolt_cooldown)

	var aim: Vector3 = aim_direction()
	_face(aim)  # Face the target instantly when casting.
	var projectile := projectile_scene.instantiate() as Projectile
	projectile.direction = aim
	projectile.attacker = self
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = global_position + Vector3.UP * 1.2 + aim * 0.8
