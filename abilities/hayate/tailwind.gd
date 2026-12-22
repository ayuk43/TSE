extends Move
## Hayate's passive: each of her hits gives +5% move speed for 3 s, stacking up
## to +25%. New hits refresh the timer.

@export var bonus_per_hit: float = 0.05
@export var max_bonus: float = 0.25
@export var duration: float = 3.0

var _stacks: int = 0
var _time_left: float = 0.0


func use() -> bool:
	return false  # Passives can't be pressed.


func on_owner_hit(_target: Node, _hit: Hit, _damage_dealt: float = 0.0) -> void:
	_stacks = mini(_stacks + 1, roundi(max_bonus / bonus_per_hit))
	_time_left = duration


## The Player multiplies her walking speed by this.
func speed_multiplier() -> float:
	return 1.0 + _stacks * bonus_per_hit


func _physics_process(delta: float) -> void:
	if _time_left > 0.0:
		_time_left -= delta
		if _time_left <= 0.0:
			_stacks = 0


func hud_status() -> String:
	return "+%d%% speed" % roundi(_stacks * bonus_per_hit * 100.0) if _stacks > 0 else "Hit to speed up"


func status_text() -> String:
	return "%s: +%d%% speed (%.1fs)" % [move_name, roundi(_stacks * bonus_per_hit * 100.0), _time_left] if _stacks > 0 else ""
