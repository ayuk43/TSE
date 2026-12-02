class_name Slow
extends StatusEffect
## The target moves slower until it ends. A new Slow refreshes the timer and
## keeps the stronger of the two.

var factor: float = 0.6  ## Speed multiplier (0.6 = 40% slower).


func _init(p_source: Node3D = null, p_duration: float = 1.5, p_factor: float = 0.6) -> void:
	id = &"slow"
	source = p_source
	time_left = p_duration
	factor = p_factor


func merge(incoming: StatusEffect) -> void:
	super(incoming)
	factor = minf(factor, (incoming as Slow).factor)


func speed_factor() -> float:
	return factor


func label() -> String:
	return "Slowed"
