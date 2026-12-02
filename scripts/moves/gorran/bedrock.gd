extends Move
## Gorran's passive: standing still for 1 s gives him a shield worth 10% of his
## max health (16 for 160). The shield takes damage before his health. He has
## to move and stand still again to earn another one.

@export var still_time: float = 1.0       ## Seconds standing still needed.
@export var shield_fraction: float = 0.1  ## Of max health.
@export var still_speed: float = 0.3      ## Below this speed (m/s) counts as still.

var _still: float = 0.0
var _granted: bool = false


func use() -> bool:
	return false  # Passives can't be pressed.


func _physics_process(delta: float) -> void:
	if fighter == null or fighter.is_knocked_out:
		_still = 0.0
		return
	var standing_still: bool = fighter.horizontal_speed() < still_speed and fighter.is_on_floor() and not fighter.is_busy()
	if not standing_still:
		_still = 0.0
		_granted = false
		return
	_still += delta
	if _still >= still_time and not _granted:
		_granted = true
		fighter.health.grant_shield(fighter.health.max_health * shield_fraction)
		Vfx.ground_circle(fighter, fighter.global_position, 1.0, Vfx.EARTH_LIGHT, 0.4, 0.6)


func hud_status() -> String:
	var shield: float = fighter.health.shield
	return "Shield %d" % ceili(shield) if shield > 0.0 else "Stand still 1s"


func status_text() -> String:
	var shield: float = fighter.health.shield
	return "%s shield: %d" % [move_name, ceili(shield)] if shield > 0.0 else ""
