class_name Root
extends StatusEffect
## The target is stuck in place (e.g. mud) but can still attack.


func _init(p_source: Node3D = null, p_duration: float = 1.5) -> void:
	id = &"root"
	source = p_source
	time_left = p_duration


func speed_factor() -> float:
	return 0.0


func label() -> String:
	return "Rooted"
