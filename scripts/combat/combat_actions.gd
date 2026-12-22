class_name CombatActions
extends Node
## The shared martial-arts moves every fighter has, on top of its own kit:
##   Dodge          Ctrl + a direction, or double-tap a direction key. Short
##                  invulnerability; each element dodges in its own style.
##   Perfect dodge  dodging an attack right as it lands: slow motion, the dodge
##                  comes straight back, and your next blows hit harder.
##   Forward lunge  hold forward + attack with an enemy a few metres ahead.
##   Back launcher  hold back + attack: an uppercut that throws the enemy up
##                  (jump straight after it to follow them).
##   Aerial chain   attack in the air: quick hits that keep you both up there,
##                  ending in a dive kick (or back + attack in the air).
## Every number is in data/combat_tuning.tres. The Player adds this node itself.

enum State { NONE, DODGE, LUNGE, STRIKE, DIVE }

var fighter: Player
var tuning: CombatTuning

var state: State = State.NONE
var _time: float = 0.0
var _velocity: Vector3 = Vector3.ZERO

# Dodge
var _charges: int = 2
var _recharge: float = 0.0
var _air_dodges_used: int = 0
var _iframes_left: float = 0.0
var _dodge_elapsed: float = 99.0  # Seconds since the last dodge started.
var _perfect_used: bool = false
var _armor_left: float = 0.0      # Earth's Stone Step.
var _counter_left: float = 0.0    # Perfect-dodge damage bonus.
var _last_tap: Dictionary = {}    # Direction key -> time of its last press.

# Strikes (lunge, launcher, aerial hits)
var _strike_kind: StringName = &""
var _strike_at: float = 0.0
var _strike_done: bool = false
var _strike_length: float = 0.0
var _landed: bool = false          # The current strike connected (opens cancels).
var _lunge_target: Node3D = null
var _aerial_count: int = 0
var _aerial_queued: bool = false
var _air_spent: bool = false        # Dove already: no more air attacks until landing.
var _follow_jump_left: float = 0.0  # Time left to jump after a launcher.

var _dodge_length: float = 0.0
var _afterimage_left: float = 0.0
var _afterimage_timer: float = 0.0


func setup(owner_fighter: Player) -> void:
	fighter = owner_fighter
	tuning = owner_fighter.tuning if owner_fighter.tuning else CombatTuning.shared()
	_charges = tuning.dodge_charges


# ---------------------------------------------------------------- questions

## True while a dodge makes the fighter untouchable.
func is_invulnerable() -> bool:
	return _iframes_left > 0.0


## True while one of these moves is running (other moves wait).
func is_active() -> bool:
	return state != State.NONE


## True when a strike of ours has landed and its recovery may be cancelled.
func in_cancel_window() -> bool:
	return tuning.cancels_enabled and state == State.STRIKE and _strike_done and _landed


## Damage multiplier from a perfect dodge (1 = none).
func damage_multiplier() -> float:
	return 1.0 + tuning.perfect_counter_bonus if _counter_left > 0.0 else 1.0


## Damage-taken multiplier (Earth's Stone Step armour).
func damage_taken_multiplier() -> float:
	return tuning.earth_dodge_armor if _armor_left > 0.0 else 1.0


## Dodges ready to use (for the HUD).
func dodges_ready() -> int:
	return _charges


## A launcher just landed: a jump now goes extra high to follow.
func follow_jump_ready() -> bool:
	return _follow_jump_left > 0.0


func use_follow_jump() -> float:
	_follow_jump_left = 0.0
	stop()
	return tuning.launcher_follow_jump


## Ends whatever is running (knocked out, switched fighter, cancelled).
func stop() -> void:
	if state != State.NONE:
		state = State.NONE
		fighter.end_action()
	_iframes_left = 0.0
	_lunge_target = null
	_aerial_queued = false


# ---------------------------------------------------------------- dodge

## Human input: Ctrl + direction, or a double-tapped direction key.
func read_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"block"):
		var direction: Vector3 = fighter.input_direction()
		if direction != Vector3.ZERO:
			try_dodge(direction)
		return
	for action: StringName in [&"move_forward", &"move_back", &"move_left", &"move_right"]:
		if event.is_action_pressed(action):
			var now: float = Time.get_ticks_msec() / 1000.0
			if now - float(_last_tap.get(action, -10.0)) <= tuning.double_tap_window:
				_last_tap[action] = -10.0
				try_dodge(fighter.key_direction(action))
			else:
				_last_tap[action] = now
			return


## Dodges along `direction` (flat). Returns true if it started.
func try_dodge(direction: Vector3) -> bool:
	direction.y = 0.0
	if direction.length() < 0.1 or _charges <= 0 or not fighter.can_act():
		return false
	if fighter.is_busy() and not fighter.can_cancel():
		return false
	var airborne: bool = not fighter.is_on_floor() and fighter.flight_time_left <= 0.0
	var air_uses: int = tuning.air_dodges + (tuning.air_dodge_extra_air_uses if _element() == CharacterLook.Element.AIR else 0)
	if airborne and _air_dodges_used >= air_uses:
		return false
	fighter.cancel_for_move()
	stop()
	direction = direction.normalized()
	if airborne:
		_air_dodges_used += 1
	_charges -= 1
	if _recharge <= 0.0:
		_recharge = tuning.dodge_recharge

	var distance: float = tuning.dodge_distance
	var seconds: float = tuning.dodge_time
	var iframes: float = tuning.dodge_iframes
	var start: Vector3 = fighter.global_position
	var color: Color = tint()
	match _element():
		CharacterLook.Element.EARTH:
			distance *= tuning.earth_dodge_distance
			_armor_left = tuning.earth_dodge_armor_time
			Vfx.debris(fighter, start + Vector3.UP * 0.2, color.darkened(0.2), 6, 0.18, 1.2)
		CharacterLook.Element.WATER:
			distance *= tuning.water_dodge_distance
			Vfx.particles(fighter, start + Vector3.UP * 0.4, color, 26, 3.0)
		CharacterLook.Element.FIRE:
			seconds *= tuning.fire_dodge_time
			iframes = maxf(iframes * tuning.fire_dodge_time, seconds)
			Vfx.burst(fighter, start + Vector3.UP * 0.9, tuning.fire_dodge_radius * 0.6, color, 0.3)
			for target: Node3D in Melee.find_targets(fighter, start + Vector3.UP, tuning.fire_dodge_radius, start + Vector3.UP):
				Hit.deliver(target, Hit.new(fighter.scaled_damage(tuning.fire_dodge_damage), fighter))
		CharacterLook.Element.AIR:
			iframes += tuning.air_dodge_iframe_bonus
			Vfx.swirl(fighter, start, 1.0, color, 0.4)
	_iframes_left = iframes
	_dodge_elapsed = 0.0
	_perfect_used = false
	_velocity = direction * distance / maxf(seconds, 0.01)
	state = State.DODGE
	_time = 0.0
	_dodge_length = seconds
	_afterimage_left = seconds
	# Lean the dodge to the side the body moves toward.
	var right: Vector3 = fighter.facing().cross(Vector3.UP)
	fighter.start_action(seconds, &"dodge_right" if direction.dot(right) >= 0.0 else &"dodge_left", 0.0, true)
	return true


## An attack reached us while invulnerable. Close enough to the dodge's start
## = perfect dodge.
func on_dodged(hit: Hit) -> void:
	if hit.is_damage_over_time or _perfect_used or _dodge_elapsed > tuning.perfect_window:
		return
	if not is_instance_valid(hit.attacker) or hit.attacker == fighter:
		return
	_perfect_used = true
	_charges = tuning.dodge_charges  # The dodge comes straight back.
	_counter_left = tuning.perfect_counter_time
	TimeControl.slow_motion(tuning.perfect_slow_scale, tuning.perfect_slow_time)
	_afterimage_left = maxf(_afterimage_left, 0.4)
	Vfx.flash(fighter, fighter.global_position + Vector3.UP, tint(), 6.0, 6.0, 0.3)
	Vfx.ground_circle(fighter, fighter.global_position + Vector3.UP * 0.05, 2.2, tint(), 0.5, 0.5)
	ElementReactions.popup_text(fighter, fighter.global_position + Vector3.UP * 2.3, "PERFECT DODGE", Color(1.0, 0.92, 0.5))


# ---------------------------------------------------------------- attacks

## A combo button was pressed. Returns true if it became a lunge, launcher,
## aerial hit or dive kick (the normal combo then doesn't run).
func try_attack(_action: StringName) -> bool:
	if not fighter.can_act() or fighter.is_blocking:
		return false
	var flying: bool = fighter.flight_time_left > 0.0
	var airborne: bool = not fighter.is_on_floor() and not flying
	var intent: float = fighter.input_direction().dot(fighter.aim_direction())  # +1 forward, -1 back
	if airborne:
		return _air_attack(intent)
	if flying or fighter.combo.is_swinging() and not fighter.can_cancel():
		return false
	if fighter.is_doing_action() and not fighter.can_cancel():
		return false
	if intent < -0.6:
		_start_strike(&"launcher")
		return true
	if intent > 0.6 and not fighter.combo.is_swinging():
		var target: Node3D = Aim.target_in_cone(fighter, fighter.aim_direction(), tuning.lunge_max_range, 35.0)
		if target and _flat_distance(target) >= tuning.lunge_min_range:
			_start_lunge(target)
			return true
	return false


func _air_attack(intent: float) -> bool:
	if state == State.DIVE or _air_spent:
		return true
	if state == State.STRIKE and _strike_kind == &"aerial":
		if _strike_done:
			_aerial_queued = true  # Next aerial hit (or the dive) when this one ends.
		return true
	if fighter.is_busy() and not fighter.can_cancel():
		return true  # Don't let the ground combo start in the air.
	if intent < -0.6 or _aerial_count >= tuning.aerial_hits:
		_start_dive()
	else:
		_start_strike(&"aerial")
	return true


func _start_lunge(target: Node3D) -> void:
	fighter.cancel_for_move()
	stop()
	_lunge_target = target
	state = State.LUNGE
	_time = 0.0
	_afterimage_left = tuning.lunge_max_range / tuning.lunge_speed
	fighter.start_action(_afterimage_left + 0.1, &"dash", 0.0, true)


func _start_strike(kind: StringName) -> void:
	fighter.cancel_for_move()
	if state != State.NONE:
		state = State.NONE
	_strike_kind = kind
	_strike_done = false
	_landed = false
	_aerial_queued = false
	_time = 0.0
	match kind:
		&"aerial":
			_strike_length = tuning.aerial_hit_time
			_aerial_count += 1
		&"launcher":
			_strike_length = 0.5
		_:
			_strike_length = 0.4
	_strike_at = _strike_length * 0.4
	state = State.STRIKE
	var aim: Vector3 = _face_enemy(tuning.lunge_max_range)
	var pose: StringName = {&"aerial": &"aerial", &"launcher": &"launcher"}.get(kind, &"lunge_strike")
	fighter.start_action(_strike_length, pose, 0.25 if kind != &"aerial" else 0.6, false)
	if kind == &"aerial":
		fighter.velocity.y = maxf(fighter.velocity.y, tuning.aerial_hover)
	fighter.face(aim)


func _start_dive() -> void:
	fighter.cancel_for_move()
	stop()
	var aim: Vector3 = _face_enemy(8.0)
	var angle: float = deg_to_rad(tuning.dive_angle)
	_velocity = (aim * cos(angle) + Vector3.DOWN * sin(angle)) * tuning.dive_speed
	state = State.DIVE
	_time = 0.0
	_afterimage_left = 1.0
	_aerial_count = tuning.aerial_hits
	_air_spent = true
	fighter.start_action(1.0, &"dive_kick", 0.0, true)


# ---------------------------------------------------------------- every frame

func _physics_process(delta: float) -> void:
	if fighter == null:
		return
	_dodge_elapsed += delta
	_iframes_left = maxf(_iframes_left - delta, 0.0)
	_armor_left = maxf(_armor_left - delta, 0.0)
	_counter_left = maxf(_counter_left - delta, 0.0)
	_follow_jump_left = maxf(_follow_jump_left - delta, 0.0)
	if _charges < tuning.dodge_charges:
		_recharge -= delta
		if _recharge <= 0.0:
			_charges += 1
			_recharge = tuning.dodge_recharge if _charges < tuning.dodge_charges else 0.0
	if fighter.is_on_floor():
		_air_dodges_used = 0
		if state != State.DIVE:
			_air_spent = false
		if state != State.STRIKE or _strike_kind != &"aerial":
			_aerial_count = 0
	_update_afterimages(delta)
	if fighter.is_knocked_out or fighter.status_effects.is_stunned():
		if state != State.NONE:
			stop()
		return
	_time += delta
	match state:
		State.DODGE:
			_drive(_velocity)
			if _time >= _dodge_length:
				_finish_drive()
		State.LUNGE:
			_update_lunge()
		State.STRIKE:
			_update_strike()
		State.DIVE:
			_update_dive()


func _drive(velocity: Vector3) -> void:
	fighter.velocity = velocity
	fighter.move_and_slide()


func _finish_drive() -> void:
	var flat := Vector3(_velocity.x, 0.0, _velocity.z)
	state = State.NONE
	fighter.end_action()
	fighter.velocity = flat.normalized() * fighter.move_speed * 0.5 if flat.length() > 0.1 else Vector3.ZERO


func _update_lunge() -> void:
	if not is_instance_valid(_lunge_target) or _time > tuning.lunge_max_range / tuning.lunge_speed + 0.1:
		_finish_drive()
		return
	var to: Vector3 = _lunge_target.global_position - fighter.global_position
	to.y = 0.0
	if to.length() <= 1.3:
		fighter.velocity = Vector3.ZERO
		state = State.NONE
		fighter.end_action()
		_start_strike(&"lunge")
		return
	_velocity = to.normalized() * tuning.lunge_speed
	fighter.face(to.normalized())
	_drive(_velocity)


func _update_strike() -> void:
	if not _strike_done and _time >= _strike_at:
		_strike_done = true
		_land_strike()
	if _time >= _strike_length:
		state = State.NONE
		fighter.end_action()
		if _strike_kind == &"aerial" and _aerial_queued and not fighter.is_on_floor():
			if _aerial_count >= tuning.aerial_hits:
				_start_dive()
			else:
				_start_strike(&"aerial")


func _land_strike() -> void:
	var aim: Vector3 = _face_enemy(3.0)
	var reach: float = 1.3
	var damage: float = tuning.lunge_damage
	var push: float = tuning.lunge_knockback
	var lift: float = 0.0
	match _strike_kind:
		&"launcher":
			reach = tuning.launcher_reach
			damage = tuning.launcher_damage
			push = 1.0
			lift = tuning.launcher_lift
		&"aerial":
			reach = tuning.aerial_reach
			damage = tuning.aerial_damage
			push = 1.0
			lift = tuning.aerial_juggle_lift
			fighter.velocity.y = maxf(fighter.velocity.y, tuning.aerial_hover)
	var targets: Array[Node3D] = Melee.targets_in_front(fighter, aim, reach, 1.1)
	for target: Node3D in targets:
		var hit := Hit.new(fighter.scaled_damage(damage), fighter, Melee.push_away(fighter.global_position, target, push, 0.0, aim))
		hit.knockback.y = 0.0  # The lift is SET below, so juggles don't climb forever.
		hit.is_melee = true
		hit.is_finisher = _strike_kind == &"launcher"
		if Hit.deliver(target, hit) > 0.0 or not (target is Player):
			_landed = true
		if target is CharacterBody3D and lift > 0.0:
			(target as CharacterBody3D).velocity.y = lift
		Vfx.burst(fighter, target.global_position + Vector3.UP * 1.1, 0.5, tint(), 0.2)
	if _landed and _strike_kind == &"launcher":
		_follow_jump_left = 0.6


func _update_dive() -> void:
	_drive(_velocity)
	var chest: Vector3 = fighter.global_position + Vector3.UP * 0.6
	var touching: bool = not Melee.find_targets(fighter, chest, 1.0, chest).is_empty()
	if fighter.is_on_floor() or touching or _time > 1.0:
		_dive_impact()


func _dive_impact() -> void:
	state = State.NONE
	fighter.end_action()
	var center: Vector3 = fighter.global_position
	for target: Node3D in Melee.find_targets(fighter, center + Vector3.UP * 0.6, tuning.dive_radius, center + Vector3.UP):
		var hit := Hit.new(fighter.scaled_damage(tuning.dive_damage), fighter,
			Melee.push_away(center, target, tuning.dive_knockback, 3.0, fighter.facing()))
		hit.is_melee = true
		hit.is_finisher = true
		Hit.deliver(target, hit)
	Vfx.ground_circle(fighter, center + Vector3.UP * 0.05, tuning.dive_radius, tint(), 0.4, 0.5)
	Vfx.burst(fighter, center + Vector3.UP * 0.4, tuning.dive_radius * 0.5, tint(), 0.3)
	Vfx.dust(fighter, center, tuning.dive_radius, 24)
	Player.shake_near(fighter, center, 0.12, 0.25, 12.0)
	fighter.velocity = Vector3(0.0, 4.0 if not fighter.is_on_floor() else 0.0, 0.0)


# ---------------------------------------------------------------- helpers

## Turns toward the nearest enemy roughly in front (else the aim) and returns that way.
func _face_enemy(max_range: float) -> Vector3:
	var aim: Vector3 = fighter.aim_direction()
	var target: Node3D = Aim.target_in_cone(fighter, aim, max_range, 45.0)
	if target:
		var to: Vector3 = target.global_position - fighter.global_position
		to.y = 0.0
		if to.length() > 0.05:
			aim = to.normalized()
	fighter.face(aim)
	return aim


func _flat_distance(target: Node3D) -> float:
	var to: Vector3 = target.global_position - fighter.global_position
	to.y = 0.0
	return to.length()


func _element() -> int:
	return fighter.stats.element if fighter.stats else -1


## The fighter's own colour (an envoy's outfit tint, else its element's).
func tint() -> Color:
	if fighter.stats and fighter.stats.outfit_colors.size() >= 1:
		return fighter.stats.outfit_colors[0].lightened(0.25)
	match _element():
		CharacterLook.Element.EARTH:
			return Vfx.EARTH_LIGHT
		CharacterLook.Element.WATER:
			return Vfx.WATER_LIGHT
		CharacterLook.Element.FIRE:
			return Vfx.FIRE
	return Vfx.AIR


# ---------------------------------------------------------------- afterimages

func _update_afterimages(delta: float) -> void:
	if _afterimage_left <= 0.0:
		return
	_afterimage_left -= delta
	_afterimage_timer -= delta
	if _afterimage_timer > 0.0:
		return
	_afterimage_timer = tuning.afterimage_interval
	spawn_afterimage()


## Leaves a fading, glowing copy of the body, frozen in its current pose.
func spawn_afterimage() -> void:
	var scene: Node = fighter.get_tree().current_scene
	var source: Node3D = fighter.body_root()
	if scene == null or source == null or not source.is_visible_in_tree():
		return
	var copy := source.duplicate(0) as Node3D  # No scripts, signals or groups.
	for player: Node in copy.find_children("*", "AnimationPlayer", true, false):
		player.get_parent().remove_child(player)
		player.free()  # The copy stays frozen in this pose.
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = false
	var color: Color = tint()
	color.a = tuning.afterimage_alpha
	material.albedo_color = color
	for mesh: Node in copy.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_override = material
		(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(copy)
	copy.global_transform = source.global_transform
	# Copy the bone pose of every skeleton (the duplicate starts in rest pose).
	var from_skeletons: Array[Node] = source.find_children("*", "Skeleton3D", true, false)
	var to_skeletons: Array[Node] = copy.find_children("*", "Skeleton3D", true, false)
	for k in mini(from_skeletons.size(), to_skeletons.size()):
		var a := from_skeletons[k] as Skeleton3D
		var b := to_skeletons[k] as Skeleton3D
		for bone in a.get_bone_count():
			b.set_bone_pose(bone, a.get_bone_pose(bone))
	var tween := copy.create_tween()
	tween.tween_property(material, "albedo_color:a", 0.0, tuning.afterimage_life)
	tween.tween_callback(copy.queue_free)
