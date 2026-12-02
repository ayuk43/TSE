class_name Stun
extends StatusEffect
## The target can't move or use moves until it ends.


func _init(p_source: Node3D = null, p_duration: float = 1.0) -> void:
	id = &"stun"
	source = p_source
	time_left = p_duration


func prevents_actions() -> bool:
	return true


func speed_factor() -> float:
	return 0.0


func label() -> String:
	return "Stunned"
