class_name Poison
extends StatusEffect
## Damage over time from thorns (Thorne). Doesn't stack; a new one refreshes it.

var damage_per_second: float = 2.0
var _since_tick: float = 0.0


func _init(p_source: Node3D = null, p_damage_per_second: float = 2.0, p_duration: float = 2.0) -> void:
	id = &"poison"
	source = p_source
	damage_per_second = p_damage_per_second
	time_left = p_duration


func tick(target: Node, delta: float) -> void:
	time_left -= delta
	_since_tick += delta
	if _since_tick >= 0.5:
		_since_tick -= 0.5
		var hit := Hit.new(damage_per_second * 0.5, source if is_instance_valid(source) else null)
		hit.is_damage_over_time = true
		Hit.deliver(target, hit)


func label() -> String:
	return "Poisoned"
