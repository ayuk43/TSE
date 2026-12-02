class_name Soaked
extends StatusEffect
## Drenched by water: moves slower (15% by default). Nerissa's passive heals her
## when she hits a Soaked target, and Glacier Snare freezes them for longer.

var factor: float = 0.85  ## Speed multiplier (0.85 = 15% slower).


func _init(p_source: Node3D = null, p_duration: float = 3.0, p_factor: float = 0.85) -> void:
	id = &"soaked"
	source = p_source
	time_left = p_duration
	factor = p_factor


func speed_factor() -> float:
	return factor


func label() -> String:
	return "Soaked"
