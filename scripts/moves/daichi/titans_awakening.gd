extends Move
## Daichi's ultimate (F, costs 100 energy): slams the ground (60 damage around
## him) and grows into a titan for 6 s. While a titan he takes 40% less damage,
## and each of his hits makes rock erupt under the target (+8 damage).

@export var damage: float = 60.0
@export var radius: float = 4.0       ## Slam size.
@export var launch: float = 5.0
@export var push: float = 5.0
@export var duration: float = 6.0
@export var damage_reduction: float = 0.4  ## 0.4 = takes 40% less damage.
@export var growth: float = 1.3            ## Visual size while a titan.
@export_group("Rock eruptions")
@export var eruption_damage: float = 8.0

var _time_left: float = 0.0


func _perform() -> void:
	fighter.start_action(0.6, &"slam", 0.0)
	var tween := fighter.create_tween()
	tween.tween_method(fighter.set_model_size, 1.0, growth, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not await wait(0.35):
		return
	var spot: Vector3 = fighter.global_position
	Vfx.ground_circle(fighter, spot, radius, Vfx.EARTH, 0.6, 0.6)
	Vfx.burst(fighter, spot + Vector3.UP * 0.5, 1.8, Vfx.EARTH_LIGHT, 0.4)
	Vfx.debris(fighter, spot, Vfx.EARTH, 14, 0.35, radius)
	var center: Vector3 = spot + Vector3.UP * 1.0
	for target: Node3D in Melee.find_targets(fighter, center, radius, center):
		var hit := Hit.new(scaled(damage), fighter, Melee.push_away(spot, target, push, launch, fighter.aim_direction()))
		hit.is_finisher = true
		Hit.deliver(target, hit)
	_time_left = duration


func is_active() -> bool:
	return _time_left > 0.0


## The Player multiplies incoming damage by this.
func damage_taken_multiplier() -> float:
	return 1.0 - damage_reduction if is_active() else 1.0


## Called by the Player for each of Daichi's hits that lands.
func on_owner_hit(target: Node, _hit: Hit, _damage_dealt: float = 0.0) -> void:
	if not is_active() or not is_instance_valid(target) or not target is Node3D:
		return
	var spot: Vector3 = (target as Node3D).global_position
	Vfx.column(fighter, spot, 0.6, 1.6, Vfx.EARTH_LIGHT, 0.35)
	Vfx.debris(fighter, spot, Vfx.EARTH, 5, 0.2, 1.0)
	var eruption := Hit.new(scaled(eruption_damage), fighter, Vector3.UP * 2.0)
	eruption.is_secondary = true  # Doesn't trigger another eruption.
	Hit.deliver(target, eruption)


func hud_status() -> String:
	return "Titan %.1fs" % _time_left if is_active() else super()


func status_text() -> String:
	return "Titan: %d%% less damage taken (%.1fs)" % [roundi(damage_reduction * 100.0), _time_left] if is_active() else ""


func _physics_process(delta: float) -> void:
	if _time_left <= 0.0:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		_time_left = 0.0
		fighter.create_tween().tween_method(fighter.set_model_size, growth, 1.0, 0.3)
