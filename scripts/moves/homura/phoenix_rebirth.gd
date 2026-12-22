extends Move
## Homura's ultimate (F, costs 100 energy): leaps toward where you aim and crashes
## down in an explosion (70 damage, launches targets). For 5 s after landing,
## if Homura would be knocked out she revives once with 25% health instead.

@export var damage: float = 70.0
@export var max_distance: float = 10.0  ## Leap range (stops before walls).
@export var leap_time: float = 0.7
@export var leap_height: float = 4.0    ## Clears every cover block.
@export var radius: float = 3.5         ## Explosion size.
@export var launch: float = 6.0
@export var push: float = 6.0
@export_group("Rebirth")
@export var revive_window: float = 5.0
@export var revive_health_fraction: float = 0.25

var _leap: Leap = null
var _revive_left: float = 0.0


func _perform() -> void:
	var aim: Vector3 = fighter.aim_direction()
	fighter.face(aim)
	_leap = Leap.new(fighter.global_position, Leap.landing_point(fighter, aim, max_distance), leap_height, leap_time)
	fighter.start_action(leap_time + 0.25, &"dive", 0.0, true)  # The move drives movement.


func is_revive_ready() -> bool:
	return _revive_left > 0.0


## Called by the Player when its health hits 0. Returns true if Homura revived.
func try_prevent_death() -> bool:
	if _revive_left <= 0.0:
		return false
	_revive_left = 0.0
	fighter.health.revive_to(fighter.health.max_health * revive_health_fraction)
	Vfx.burst(fighter, fighter.global_position + Vector3.UP * 1.0, 2.5, Vfx.FIRE_LIGHT, 0.6)
	Vfx.column(fighter, fighter.global_position, 1.2, 3.5, Vfx.FIRE_LIGHT, 0.8)
	return true


func hud_status() -> String:
	if _revive_left > 0.0:
		return "Rebirth %.1fs" % _revive_left
	return super()


## Shown on the HUD status line while it matters.
func status_text() -> String:
	return "Rebirth ready: you'll revive if knocked out" if _revive_left > 0.0 else ""


func _physics_process(delta: float) -> void:
	_revive_left = maxf(_revive_left - delta, 0.0)
	if _leap and _leap.step(fighter, delta):
		var spot: Vector3 = _leap.to
		_leap = null
		_land(spot)


func _land(spot: Vector3) -> void:
	# A compact blast plus a ground ring showing the full damage area (a huge
	# see-through ball would cover the whole screen from the camera).
	Vfx.burst(fighter, spot + Vector3.UP * 0.8, 1.6, Vfx.FIRE, 0.45)
	Vfx.column(fighter, spot, 1.0, 3.0, Vfx.FIRE_LIGHT, 0.5)
	Vfx.ground_circle(fighter, spot, radius, Vfx.FIRE, 0.6, 0.6)
	FrozenFloor.melt_in_sphere(fighter, spot, radius)
	var center: Vector3 = spot + Vector3.UP * 1.0
	for target: Node3D in Melee.find_targets(fighter, center, radius, center):
		var hit := Hit.new(scaled(damage), fighter, Melee.push_away(spot, target, push, launch, fighter.aim_direction()))
		hit.is_finisher = true
		Hit.deliver(target, hit)
	_revive_left = revive_window
