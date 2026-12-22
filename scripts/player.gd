class_name Player
extends CharacterBody3D
## Third-person fighter: moves relative to the camera, jumps, and uses the
## eight move slots of its fighter (left/right click, Q, E, R, Shift, F, passive).
##
## Health, energy, cooldowns, combo timing and status effects live in child
## nodes. The fighter's numbers come from `stats` (a file in data/fighters/),
## and its moves from stats.moves_scene (e.g. characters/homura/homura_moves.tscn).

## Emitted after switching to another fighter (the HUD rebuilds its move bar).
signal fighter_changed
## Emitted when a move starts a timed action (the character animator plays its clip).
signal action_started(pose: StringName, seconds: float)
## Emitted when this fighter's health reaches zero (the match shows Victory / Defeat).
signal defeated

## Every element's numbers (damage, speed, cooldowns...).
const BALANCE_PATH: String = "res://data/balance.tres"

@export var stats: FighterStats
## Use the imported character (Model/XBot) with Mixamo animations. Turn off to go
## back to the simple shape-body with its code-made animation.
@export var use_animated_model: bool = true
## Shared tuning: cooldowns and energy gain (data/combat_tuning.tres).
@export var tuning: CombatTuning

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

@export_group("Flight (Hayate's Updraft)")
## Gravity while flying, as a fraction of normal (low = glides down slowly).
@export var flight_gravity_scale: float = 0.15
## Fastest fall while flying (m/s).
@export var flight_max_fall: float = 1.5
## Climb speed while holding Space in flight (m/s).
@export var flight_rise_speed: float = 3.5
## Flight never goes above this height (the ceiling is at 8 m).
@export var flight_max_height: float = 6.5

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
## Dodge, perfect dodge, lunge, launcher, aerial chain, dive kick (added in _ready).
var actions: CombatActions
## data/balance.tres (loaded when the game starts).
var balance: Balance
## Set for a computer-controlled fighter (a child node named "BotBrain"): it
## steers instead of the keyboard and mouse. null = the human player.
var controller: Node = null
## False in a match: a knocked-out fighter stays down (the match ends instead).
var respawns: bool = true
## True while the match countdown runs (or after it ends): can't move or act.
var frozen: bool = false
## Tab (switch fighter) and T (hurt yourself) work only in practice.
var allow_training_keys: bool = true
var is_knocked_out: bool = false
## True while Ctrl is held (and the fighter is free to block). The animator reads it.
var is_blocking: bool = false
## Seconds of flight left (Hayate's Updraft). While > 0 she glides and can climb.
var flight_time_left: float = 0.0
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
var _flight_elapsed: float = 0.0
var _shake_strength: float = 0.0
var _shake_time: float = 0.0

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
	GameSettings.ensure_input_actions()
	balance = load(BALANCE_PATH) as Balance
	if tuning == null:
		tuning = CombatTuning.shared()
	actions = CombatActions.new()
	actions.name = "CombatActions"
	add_child(actions)
	actions.setup(self)
	add_to_group(&"fighters")
	add_to_group(&"hittable")  # Aim help looks for these.
	controller = get_node_or_null("BotBrain")
	if controller:
		remove_from_group("player")  # The HUD and camera follow the human only.
		$CameraPivot/SpringArm3D/Camera3D.current = false
	elif GameSettings.selected_fighter:
		stats = GameSettings.selected_fighter  # Chosen in the main menu.
	if stats == null:
		stats = FighterStats.new()  # Safe defaults if no data file is assigned.
	_apply_stats()
	_choose_body()
	combo.swing_started.connect(func(_index: int) -> void: face(aim_direction()))
	health.died.connect(_on_died)
	_spawn_position = global_position
	if controller == null:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Shows either the imported character or the shape-body (never both).
func _choose_body() -> void:
	var animated: bool = uses_animated_model()
	if has_node("Model/XBot"):
		$Model/XBot.visible = animated
	$Model/Hips.visible = not animated
	$Model.set_physics_process(not animated)  # The shape-body's code animation.


## True when the imported, Mixamo-animated character is shown.
func uses_animated_model() -> bool:
	return use_animated_model and has_node("Model/XBot")


## Health, speed, outfit, size and moves from `stats`.
func _apply_stats() -> void:
	health.set_max(stats.max_health)
	move_speed = stats.move_speed
	var numbers: Resource = element_balance()
	if numbers and not stats.own_body_numbers:  # Health and speed from data/balance.tres.
		health.set_max(numbers.max_health)
		move_speed = numbers.move_speed
	var envoy: EnvoyTuning = envoy_tuning()
	if envoy:  # A sub-element envoy: from data/combat_tuning.tres.
		health.set_max(envoy.max_health)
		move_speed = envoy.move_speed
	_look.element = stats.element
	_look.custom_colors = stats.outfit_colors
	_model.visible = true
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
	actions.stop()
	end_action()
	flight_time_left = 0.0
	collision_mask = 5  # In case a pass-through dash was cut short.
	status_effects.clear()
	cooldowns.clear()
	energy.current = 0.0
	stats = new_stats
	_apply_stats()
	fighter_changed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if controller:
		return  # A bot doesn't read the keyboard.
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

	actions.read_input(event)  # Dodge: Ctrl + direction, or double-tap a direction.
	for action: StringName in _moves_by_action:
		if event.is_action_pressed(action):
			_moves_by_action[action].use()
			return
	# Extra combo buttons (Z, X...): the basic attack runs those combos too.
	if combo.library and get_move(Move.Slot.BASIC) is ComboAttack:
		for chain: ComboChain in combo.library.combos:
			if chain and event.is_action_pressed(chain.input_action):
				(get_move(Move.Slot.BASIC) as ComboAttack).use_combo(chain.input_action)
				return
	if not allow_training_keys:
		return
	if event.is_action_pressed("training_self_damage"):
		take_damage(training_damage)
	elif event.is_action_pressed("training_switch_fighter") and training_roster.size() > 1:
		var index: int = training_roster.find(stats)
		set_fighter(training_roster[(index + 1) % training_roster.size()])


func _physics_process(delta: float) -> void:
	_update_action(delta)
	# You can block whenever you're not in the middle of a move.
	var wants_block: bool = controller.wants_block() if controller else Input.is_action_pressed("block")
	is_blocking = wants_block and can_act() and not is_busy() and not actions.is_active()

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

	# Gravity and jumping (or flying).
	var flying: bool = flight_time_left > 0.0
	if flying:
		_update_flight(delta)
	elif not is_on_floor():
		velocity += get_gravity() * delta
	var jump_pressed: bool = controller.wants_jump() if controller else Input.is_action_just_pressed("jump")
	if jump_pressed and is_on_floor() and actions.follow_jump_ready() and not frozen:
		velocity.y = actions.use_follow_jump()  # Jump after a launcher: follow the enemy up.
	elif jump_pressed and is_on_floor() and (not is_doing_action() or can_cancel()) and not flying and not frozen:
		cancel_for_move()
		velocity.y = jump_velocity

	# WASD input, rotated so "forward" means "the way the camera is facing".
	var direction: Vector3 = input_direction()

	# Ease the horizontal velocity toward the target instead of snapping to it.
	var speed: float = move_speed * status_effects.speed_multiplier() * speed_bonus()
	if combo.is_swinging():
		speed *= attack_move_factor
	if is_doing_action():
		speed *= _action_move_factor
	if is_blocking:
		speed *= block_move_factor
	var target_velocity: Vector3 = direction * speed
	var rate: float
	if not is_on_floor() and not flying:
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
	action_started.emit(pose, seconds)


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


## True when a combo hit (or lunge / launcher / aerial hit) has already landed
## its blow, so a skill, heavy, dodge or jump may cut its recovery short.
func can_cancel() -> bool:
	if tuning and not tuning.cancels_enabled:
		return false
	if actions.in_cancel_window():
		return true
	return combo.is_swinging() and combo.past_hit_frame() and not is_doing_action()


## Stops a cancellable combo hit or strike so a new move can start right away.
func cancel_for_move() -> void:
	if combo.is_swinging() and (combo.past_hit_frame() or not is_doing_action()):
		combo.cancel()
	if actions.in_cancel_window():
		actions.stop()


## False while knocked out or stunned.
func can_act() -> bool:
	return not is_knocked_out and not frozen and not status_effects.is_stunned()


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
	if actions.is_invulnerable():
		actions.on_dodged(hit)  # Dodged it (maybe a perfect dodge).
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
	energy.add(taken * stats.energy_per_damage_taken * _energy_multiplier())
	if taken > 0.0:
		for move: Move in moves:
			if move.has_method("on_owner_hurt"):
				move.on_owner_hurt(hit, taken)  # e.g. Pain Mirror, Living Water.
	DamageNumber.spawn(self, global_position + Vector3.UP * 1.6, taken, DamageNumber.PLAYER_HURT_COLOR, hit.is_finisher)
	return taken


## Kept so older code and the training key can call take_damage(amount).
func take_damage(amount: float) -> void:
	receive_hit(Hit.new(amount))


## Called (through Hit.deliver) whenever one of our attacks deals damage.
## Gives energy, and lets moves react (e.g. Titan's Awakening rock eruptions).
func on_hit_landed(damage_dealt: float, target: Node = null, hit: Hit = null) -> void:
	energy.add(damage_dealt * stats.energy_per_damage_dealt * _energy_multiplier())
	if hit and hit.is_melee and tuning and damage_dealt > 0.0:
		# Hit-stop and a small shake sell the impact of a close blow.
		TimeControl.hit_stop(tuning.hit_stop_heavy if hit.is_finisher else tuning.hit_stop_light, tuning.hit_stop_time_scale)
		shake_camera(tuning.hit_shake_heavy if hit.is_finisher else tuning.hit_shake_light, 0.12)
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


## Cooldown for one of this fighter's slots from the tuning file (-1 = not set there).
## This fighter's numbers from data/balance.tres (FireBalance, WaterBalance...).
func element_balance() -> Resource:
	if balance == null:
		balance = load(BALANCE_PATH) as Balance
	return balance.for_element(stats.element) if balance and stats else null


## This envoy's numbers from data/combat_tuning.tres (null for the main four).
func envoy_tuning() -> EnvoyTuning:
	var table: CombatTuning = tuning if tuning else CombatTuning.shared()
	return table.envoy(stats.tuning_id) if table and stats else null


## Shakes this fighter's camera (only the human's camera is shown).
func shake_camera(strength: float, seconds: float) -> void:
	if strength >= _shake_strength or _shake_time <= 0.0:
		_shake_strength = strength
	_shake_time = maxf(_shake_time, seconds)


## Shakes the camera of every fighter within `radius` of `center`, more when closer.
static func shake_near(near: Node, center: Vector3, strength: float, seconds: float, radius: float = 20.0) -> void:
	for fighter: Node in near.get_tree().get_nodes_in_group(&"fighters"):
		var distance: float = (fighter as Node3D).global_position.distance_to(center)
		if distance < radius:
			(fighter as Player).shake_camera(strength * (1.0 - distance / radius * 0.7), seconds)


func _process(delta: float) -> void:
	if _shake_time <= 0.0:
		return
	_shake_time -= delta
	var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
	if _shake_time <= 0.0:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
		_shake_strength = 0.0
		return
	camera.h_offset = randf_range(-1.0, 1.0) * _shake_strength
	camera.v_offset = randf_range(-1.0, 1.0) * _shake_strength


func tuned_cooldown(slot: Move.Slot) -> float:
	if tuning == null:
		return -1.0
	var table: FighterCooldowns = tuning.cooldowns_for(stats)
	return table.for_slot(slot) if table else -1.0


func _energy_multiplier() -> float:
	if balance:
		return balance.energy_gain_multiplier
	return tuning.energy_gain_multiplier if tuning else 1.0


## Walking speed multiplier from moves (e.g. Hayate's Tailwind).
func speed_bonus() -> float:
	var multiplier: float = 1.0
	for move: Move in moves:
		if move.has_method("speed_multiplier"):
			multiplier *= move.speed_multiplier()
	return multiplier


## Starts flying for `seconds` (gliding down slowly, Space climbs).
func start_flight(seconds: float) -> void:
	flight_time_left = seconds
	_flight_elapsed = 0.0


func _update_flight(delta: float) -> void:
	flight_time_left = maxf(flight_time_left - delta, 0.0)
	_flight_elapsed += delta
	var climbing: bool = controller.wants_jump() if controller else Input.is_action_pressed("jump")
	if climbing:
		velocity.y = maxf(velocity.y - get_gravity().length() * delta, flight_rise_speed)
	elif velocity.y > 0.0:
		velocity += get_gravity() * delta  # Still rising from the launch: normal gravity.
	else:
		velocity += get_gravity() * flight_gravity_scale * delta  # Gliding down slowly.
	velocity.y = maxf(velocity.y, -flight_max_fall)
	if global_position.y >= flight_max_height and velocity.y > 0.0:
		velocity.y = 0.0
	if is_on_floor() and velocity.y <= 0.0 and _flight_elapsed > 0.3:
		flight_time_left = 0.0  # Landed: flight over.


## All outgoing damage is multiplied by this (passives such as Burning Spirit).
func damage_multiplier() -> float:
	var multiplier: float = actions.damage_multiplier() if actions else 1.0
	for move: Move in moves:
		if move.has_method("damage_multiplier"):
			multiplier *= move.damage_multiplier()
	return multiplier


## Extra damage against one particular target (e.g. Demolition vs walls,
## Spirit Realm Rift vs the trapped enemy). Hit.deliver() asks for this.
func outgoing_damage_factor(target: Node, hit: Hit) -> float:
	var multiplier: float = 1.0
	for move: Move in moves:
		if move.has_method("damage_against"):
			multiplier *= move.damage_against(target, hit)
	return multiplier


## True if a damage zone can't hurt this fighter (e.g. Heat Core vs lava).
func ignores_zone(zone: Node) -> bool:
	for move: Move in moves:
		if move.has_method("ignores_zone") and move.ignores_zone(zone):
			return true
	return false


## Shows or hides the body (Desert Tempest, Root Tunnel).
func set_body_visible(shown: bool) -> void:
	_model.visible = shown


## All incoming damage is multiplied by this (blocking, Titan's Awakening...).
func damage_taken_multiplier() -> float:
	var multiplier: float = block_damage_factor if is_blocking else 1.0
	if actions:
		multiplier *= actions.damage_taken_multiplier()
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
	actions.stop()
	end_action()
	combo.cancel()
	flight_time_left = 0.0
	status_effects.clear()
	if not uses_animated_model():
		_model.rotation.x = -1.45  # Shape-body: fall forward. (The character plays "dying".)
	defeated.emit()
	if not respawns:
		return  # In a match: stay down; the match shows Victory / Defeat.
	await get_tree().create_timer(respawn_delay, false, true).timeout
	health.reset()
	global_position = _spawn_position
	velocity = Vector3.ZERO
	_model.rotation.x = 0.0
	is_knocked_out = false


# ---------------------------------------------------------------- aiming / facing

## Flat direction the camera is looking (attacks go this way).
func aim_direction() -> Vector3:
	if controller:
		return controller.aim_direction()
	var aim: Vector3 = -_camera_pivot.global_basis.z
	aim.y = 0.0
	return aim.normalized()


## Flat WASD direction relative to the camera (zero if no key is held).
func input_direction() -> Vector3:
	if frozen:
		return Vector3.ZERO
	if controller:
		return controller.move_direction()
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	return Vector3(input_dir.x, 0.0, input_dir.y).rotated(Vector3.UP, _camera_pivot.rotation.y)


## Flat direction one movement key points, relative to the camera (dodges).
func key_direction(action: StringName) -> Vector3:
	var keys: Dictionary = {&"move_forward": Vector2(0, -1), &"move_back": Vector2(0, 1),
		&"move_left": Vector2(-1, 0), &"move_right": Vector2(1, 0)}
	var v: Vector2 = keys.get(action, Vector2.ZERO)
	return Vector3(v.x, 0.0, v.y).rotated(Vector3.UP, _camera_pivot.rotation.y)


## The flat direction the body faces.
func facing() -> Vector3:
	return Vector3(-sin(_model.rotation.y), 0.0, -cos(_model.rotation.y))


## Damage with this fighter's bonuses (passives, perfect-dodge counter...).
func scaled_damage(base: float) -> float:
	return base * damage_multiplier()


## The visible body (the animated character, or the shape-body). Afterimages copy it.
func body_root() -> Node3D:
	return $Model/XBot if uses_animated_model() else $Model/Hips


## Instantly turns the model to face `direction`.
func face(direction: Vector3) -> void:
	_model.rotation.y = atan2(-direction.x, -direction.z)  # The model faces -Z.


## Smoothly turns only the visible model, so the camera does not spin with it.
func _turn_model_toward(direction: Vector3, delta: float) -> void:
	var target_yaw: float = atan2(-direction.x, -direction.z)
	_model.rotation.y = lerp_angle(_model.rotation.y, target_yaw, turn_speed * delta)
