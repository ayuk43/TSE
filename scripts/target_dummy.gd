extends CharacterBody3D
## A training dummy. Flashes red and wobbles when hit, gets pushed by knockback,
## falls over at 0 health, then stands back up with full health after a short
## delay. A few seconds after being pushed it walks back to where it started.

@export var respawn_delay: float = 2.0
@export var base_color: Color = Color(0.85, 0.7, 0.45)
@export var hit_color: Color = Color(1.0, 0.15, 0.15)
@export_group("Knockback")
## How quickly a pushed dummy slides to a stop (m/s per second).
@export var friction: float = 14.0
## Seconds after the last hit before it walks home.
@export var return_delay: float = 3.0
@export var return_speed: float = 2.0  ## m/s

var _material: StandardMaterial3D
var _motion_tween: Tween
var _is_down: bool = false
var _home: Vector3
var _since_hit: float = 0.0

@onready var health: Health = $Health
@onready var status_effects: StatusEffects = $StatusEffects
@onready var _model: Node3D = $Model
@onready var _label: Label3D = $HealthLabel
@onready var _status_label: Label3D = $StatusLabel
@onready var _collision: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	_home = global_position
	add_to_group(&"hittable")  # Aim help looks for these.
	# Each dummy gets its own material, so flashing one doesn't flash them all.
	_material = StandardMaterial3D.new()
	_material.albedo_color = base_color
	for mesh: MeshInstance3D in [$Model/Body, $Model/Head]:
		mesh.material_override = _material
	health.changed.connect(_update_label)
	status_effects.changed.connect(_update_status_label)
	_update_label()


## Called by attacks. Returns the damage actually taken.
func receive_hit(hit: Hit) -> float:
	if _is_down:
		return 0.0
	var taken: float = health.take_damage(hit.damage)
	status_effects.apply_hit(hit)
	if hit.is_damage_over_time:
		# Burn ticks etc.: small orange number, no flinch or push.
		DamageNumber.spawn(self, global_position + Vector3.UP * 1.4, taken, DamageNumber.DOT_COLOR)
	else:
		var color: Color = DamageNumber.BIG_COLOR if hit.is_finisher else DamageNumber.NORMAL_COLOR
		DamageNumber.spawn(self, global_position + Vector3.UP * 1.8, taken, color, hit.is_finisher)
		velocity += hit.knockback
		_since_hit = 0.0
		_flash()
	if health.is_dead:
		_knock_down()
	elif not hit.is_damage_over_time:
		_wobble()
	return taken


## Kept so older code and tests can still call take_damage(amount).
func take_damage(amount: float) -> void:
	receive_hit(Hit.new(amount))


func _physics_process(delta: float) -> void:
	if _is_down:
		# Collision is off while lying down. Settle onto the floor if we were
		# launched, without falling through it.
		velocity = Vector3.ZERO
		global_position.y = maxf(global_position.y - 6.0 * delta, _home.y)
		return
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Slide to a stop after a push...
	var grip: float = 0.15 if FrozenFloor.is_on_ice(self) else 1.0  # Frozen floor: slides further.
	var flat := Vector3(velocity.x, 0.0, velocity.z).move_toward(Vector3.ZERO, friction * grip * delta)
	# ...and after a while, walk back home.
	_since_hit += delta
	var to_home: Vector3 = _home - global_position
	to_home.y = 0.0
	if _since_hit > return_delay and to_home.length() > 0.05 and not status_effects.is_stunned():
		var speed: float = return_speed * status_effects.speed_multiplier()  # Slowed dummies walk slower.
		flat = to_home.normalized() * minf(speed, to_home.length() / delta)
	velocity.x = flat.x
	velocity.z = flat.z
	move_and_slide()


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
	status_effects.clear()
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
	health.reset()
	_is_down = false
	_since_hit = return_delay  # Head home straight away.
	_collision.set_deferred("disabled", false)
	_update_label()


func _restart_motion_tween() -> void:
	if _motion_tween:
		_motion_tween.kill()  # Stop any older animation so two don't fight.
	_motion_tween = create_tween()


func _update_label() -> void:
	if _is_down:
		return
	_label.text = "%d / %d" % [ceili(health.current), ceili(health.max_health)]


func _update_status_label() -> void:
	_status_label.text = status_effects.label_text()
