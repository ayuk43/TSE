class_name Silence
extends StatusEffect
## The target can't use skills (E, F, C, V, Q, Shift, R) until it ends. Combos
## and blocking still work.


func _init(p_source: Node3D = null, p_duration: float = 1.0) -> void:
	id = &"silence"
	source = p_source
	time_left = p_duration


func prevents_skills() -> bool:
	return true


func label() -> String:
	return "Silenced"
