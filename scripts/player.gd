class_name Player
extends CharacterBody3D
## Third-person fighter: moves relative to the camera, jumps, and uses the
## eight move slots of its fighter (left/right click, Q, E, R, Shift, F, passive).
##
## Health, energy, cooldowns, combo timing and status effects live in child
## nodes. The fighter's numbers come from `stats` (a file in data/fighters/),
## and its moves from stats.moves_scene (e.g. scenes/fighters/ryn_moves.tscn).

## Emitted after switching to another fighter (the HUD rebuilds its move bar).
signal fighter_changed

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
## Movement speed during combo swings, as a fraction of move_speed.
@export var attack_move_factor: float = 0.35

## Grip on frozen floor, as a fraction of normal acceleration (lower = slipperier).
@export var ice_grip: float = 0.15

@export_group("Block (Ctrl)")
## Damage taken while blocking, as a fraction (0.3 = takes 70% less).
@export var block_damage_factor: float = 0.3
## Knockback taken while blocking, as a fraction.
@export var block_knockback_factor: float = 0.3
## Movement speed while blocking, as a fraction of move_speed.
@export var block_move_factor: float = 0.4

@export_group("Camera")
@export var mouse_sensitivity: float = 0.003
@export var min_pitch_degrees: float = -70.0
@export var max_pitch_degrees: float = 20.0

@export_group("Training")
## Seconds lying down after being knocked out, before standing up at the start point.
@export var respawn_delay: float = 3.0
## Damage the T key deals to yourself (to test low-health effects). Training only.
@export var training_damage: float = 15.0
## Fighters the Tab key cycles through (training only, until the selection screen).
@export var training_roster: Array[FighterStats] = []

var moves: Array[Move] = []
var is_knocked_out: bool = false
## True while Ctrl is held (and the fighter is free to block). The animator reads it.
var is_blocking: bool = false
## The current action's pose name and 0..1 progress. The animator reads these.
var action_pose: StringName = &""
var action_progress: float = 0.0

var _moves_holder: Node = null
var _moves_by_action: Dictionary = {}  # input action -> Move
var _action_time: float = 0.0
var _action_length: float = 0.0
var _action_move_factor: float = 1.0
var _action_drives_movement: bool = false
var _spawn_position: Vector3

@onready var health: Health = $Health
@onready var energy: Energy = $Energy
@onready var cooldowns: Cooldowns = $Cooldowns
@onready var combo: BasicCombo = $BasicCombo
@onready var status_effects: StatusEffects = $StatusEffects
@onready var _model: Node3D = $Model
@onready var _look: CharacterLook = $Model/Look
@onready var _camera_pivot: Node3D = $CameraPivot
@onready var _spring_arm: SpringArm3D = $CameraPivot/SpringArm3D


func _ready() -> void:
	if stats == null:
		stats = FighterStats.new()  # Safe defaults if no data file is assigned.
	_apply_stats()
	combo.swing_started.connect(func(_index: int) -> void: face(aim_direction()))
	health.died.connect(_on_died)
	_spawn_position = global_position
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Health, speed, outfit, size and moves from `stats`.
func _apply_stats() -> void:
	health.set_max(stats.max_health)
	move_speed = stats.move_speed
	_look.element = stats.element
	_model.scale = Vector3.ONE * stats.body_scale
	_load_moves()


func _load_moves() -> void:
	if _moves_holder:
		remove_child(_moves_holder)
		_moves_holder.queue_free()
		_moves_holder = null
	moves.clear()
	_moves_by_action.clear()
	if stats.moves_scene == null:
		return
	_moves_holder = stats.moves_scene.instantiate()
	_moves_holder.name = "Moves"
	add_child(_moves_holder)
	for child: Node in _moves_holder.get_children():
		if child is Move:
			var move := child as Move
			move.setup(self)
			moves.append(move)
			var action: StringName = Move.ACTIONS[move.slot]
			if action != &"":
				_moves_by_action[action] = move


## Switches to another fighter on the spot (training; Tab key). Health, energy,
## cooldowns and effects start fresh.
func set_fighter(new_stats: FighterStats) -> void:
	end_action()
	status_effects.clear()
	cooldowns.clear()
	energy.current = 0.0
	stats = new_stats
	_apply_stats()
	fighter_changed.emit()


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
		return

	for action: StringName in _moves_by_action:
		if event.is_action_pressed(action):
			_moves_by_action[action].use()
			return
	if event.is_action_pressed("training_self_damage"):
		take_damage(training_damage)
	elif event.is_action_pressed("training_switch_fighter") and training_roster.size() > 1:
		var index: int = training_roster.find(stats)
		set_fighter(training_roster[(index + 1) % training_roster.size()])


func _physics_process(delta: float) -> void:
	_update_action(delta)
	# You can block whenever you're not in the middle of a move.
	is_blocking = Input.is_action_pressed("block") and can_act() and not is_busy()

	if is_knocked_out or status_effects.is_stunned():
		if not is_on_floor():
			velocity += get_gravity() * delta
		# Slide to a stop (knockback still carries a little).
		var still := Vector3(velocity.x, 0.0, velocity.z).move_toward(Vector3.ZERO, deceleration * delta)
		velocity.x = still.x
		velocity.z = still.z
		move_and_slide()
		return
	if _action_drives_movement:
		return  # A dash or leap is moving us this moment.

	# Gravity and jumping.
	if not is_on_floor():
		velocity += get_gravity() * delta
	if Input.is_action_just_pressed("jump") and is_on_floor() and not is_doing_action():
		velocity.y = jump_velocity

	# WASD input, rotated so "forward" means "the way the camera is facing".
	var direction: Vector3 = input_direction()

	# Ease the horizontal velocity toward the target instead of snapping to it.
	var speed: float = move_speed * status_effects.speed_multiplier()
	if combo.is_swinging():
		speed *= attack_move_factor
	if is_doing_action():
		speed *= _action_move_factor
	if is_blocking:
		speed *= block_move_factor
	var target_velocity: Vector3 = direction * speed
	var rate: float
	if not is_on_floor():
		rate = air_control
	elif direction != Vector3.ZERO:
		rate = acceleration
	else:
		rate = deceleration
	if is_on_floor() and is_on_ice():
		rate *= ice_grip  # Frozen floor: slow to start, slow to stop.
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(target_velocity, rate * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	# While attacking, keep facing the attack direction instead of the movement.
	if direction != Vector3.ZERO and not is_busy():
		_turn_model_toward(direction, delta)

	move_and_slide()


# ---------------------------------------------------------------- actions

## Starts a timed action (a cast, swing, dash...). While it runs, other moves
## wait. `move_factor` scales walking speed; `drives_movement` = the move moves
## the fighter itself (dash, leap) and normal walking/gravity pause.
func start_action(seconds: float, pose: StringName, move_factor: float = 1.0, drives_movement: bool = false) -> void:
	_action_time = 0.0
	_action_length = seconds
	_action_move_factor = move_factor
	_action_drives_movement = drives_movement
	action_pose = pose
	action_progress = 0.0


func end_action() -> void:
	_action_length = 0.0
	_action_drives_movement = false
	action_pose = &""
	action_progress = 0.0


## True during a cast/swing/dash started with start_action().
func is_doing_action() -> bool:
	return _action_time < _action_length


## True during any action or combo swing (moves can't start then).
func is_busy() -> bool:
	return is_doing_action() or combo.is_swinging()


## False while knocked out or stunned.
func can_act() -> bool:
	return not is_knocked_out and not status_effects.is_stunned()


func _update_action(delta: float) -> void:
	if not is_doing_action():
		return
	_action_time += delta
	action_progress = clampf(_action_time / _action_length, 0.0, 1.0)
	if _action_time >= _action_length:
		end_action()


# ---------------------------------------------------------------- combat

## Called by attacks that hit this fighter. Returns the damage actually taken.
func receive_hit(hit: Hit) -> float:
	if is_knocked_out:
		return 0.0
	for move: Move in moves:
		if move.has_method("blocks_hit") and move.blocks_hit(hit):
			Vfx.burst(self, global_position + Vector3.UP * 1.2, 0.5, Vfx.ICE, 0.15)
			return 0.0  # e.g. Frost Dome stops attacks from outside.
	var amount: float = hit.damage * damage_taken_multiplier()
	var taken: float = health.take_damage(amount)  # May knock out or revive (see _on_died).
	status_effects.apply_hit(hit)
	if not hit.is_damage_over_time:
		velocity += hit.knockback * (block_knockback_factor if is_blocking else 1.0)
	energy.add(taken * stats.energy_per_damage_taken)
	DamageNumber.spawn(self, global_position + Vector3.UP * 1.6, taken, DamageNumber.PLAYER_HURT_COLOR, hit.is_finisher)
	return taken


## Kept so older code and the training key can call take_damage(amount).
func take_damage(amount: float) -> void:
	receive_hit(Hit.new(amount))


## Called (through Hit.deliver) whenever one of our attacks deals damage.
## Gives energy, and lets moves react (e.g. Titan's Awakening rock eruptions).
func on_hit_landed(damage_dealt: float, target: Node = null, hit: Hit = null) -> void:
	energy.add(damage_dealt * stats.energy_per_damage_dealt)
	if hit == null or hit.is_secondary or hit.is_damage_over_time:
		return
	for move: Move in moves:
		if move.has_method("on_owner_hit"):
			move.on_owner_hit(target, hit, damage_dealt)


## Heals this fighter and shows a green number. Returns the amount healed.
func heal(amount: float) -> float:
	var healed: float = health.heal(amount)
	DamageNumber.spawn(self, global_position + Vector3.UP * 1.9, healed, DamageNumber.HEAL_COLOR, false, "+")
	return healed


## True while standing on frozen floor (slippery; Current Glide is faster).
func is_on_ice() -> bool:
	return FrozenFloor.is_on_ice(self)


## All outgoing damage is multiplied by this (passives such as Burning Spirit).
func damage_multiplier() -> float:
	var multiplier: float = 1.0
	for move: Move in moves:
		if move.has_method("damage_multiplier"):
			multiplier *= move.damage_multiplier()
	return multiplier


## All incoming damage is multiplied by this (blocking, Titan's Awakening...).
func damage_taken_multiplier() -> float:
	var multiplier: float = block_damage_factor if is_blocking else 1.0
	for move: Move in moves:
		if move.has_method("damage_taken_multiplier"):
			multiplier *= move.damage_taken_multiplier()
	return multiplier


func get_move(slot: Move.Slot) -> Move:
	for move: Move in moves:
		if move.slot == slot:
			return move
	return null


## Horizontal speed in m/s (Bedrock checks whether you stand still).
func horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


## Visual size of the model (Titan's Awakening grows it). 1 = normal for this fighter.
func set_model_size(factor: float) -> void:
	_model.scale = Vector3.ONE * stats.body_scale * factor


func _on_died() -> void:
	for move: Move in moves:
		if move.has_method("try_prevent_death") and move.try_prevent_death():
			return  # e.g. Phoenix Rebirth revived us.
	_knock_out()


## Training version of being defeated: fall down, then stand up at the start
## point with full health. (Rounds and match results come in Stage 9.)
func _knock_out() -> void:
	is_knocked_out = true
	end_action()
	status_effects.clear()
	_model.rotation.x = -1.45  # Fall forward.
	await get_tree().create_timer(respawn_delay, false, true).timeout
	health.reset()
	global_position = _spawn_position
	velocity = Vector3.ZERO
	_model.rotation.x = 0.0
	is_knocked_out = false


# ---------------------------------------------------------------- aiming / facing

## Flat direction the camera is looking (attacks go this way).
func aim_direction() -> Vector3:
	var aim: Vector3 = -_camera_pivot.global_basis.z
	aim.y = 0.0
	return aim.normalized()


## Flat WASD direction relative to the camera (zero if no key is held).
func input_direction() -> Vector3:
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	return Vector3(input_dir.x, 0.0, input_dir.y).rotated(Vector3.UP, _camera_pivot.rotation.y)


## Instantly turns the model to face `direction`.
func face(direction: Vector3) -> void:
	_model.rotation.y = atan2(-direction.x, -direction.z)  # The model faces -Z.


## Smoothly turns only the visible model, so the camera does not spin with it.
func _turn_model_toward(direction: Vector3, delta: float) -> void:
	var target_yaw: float = atan2(-direction.x, -direction.z)
	_model.rotation.y = lerp_angle(_model.rotation.y, target_yaw, turn_speed * delta)
