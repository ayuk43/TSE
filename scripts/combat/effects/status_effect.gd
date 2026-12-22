class_name StatusEffect
extends RefCounted
## Base for a timed effect on a target (Burn now; Slow, Stun, Soaked... later).
## Each effect is one small script that extends this. Attacks put effects in
## Hit.effects; the target's StatusEffects node runs them.

var id: StringName = &""
var time_left: float = 0.0
var source: Node3D = null  ## Who applied it (gets credit for its damage).


## Called once when the effect first lands on a target.
func on_added(_target: Node) -> void:
	pass


## Called when the same effect hits a target that already has it.
## Default: just refresh the timer.
func merge(incoming: StatusEffect) -> void:
	time_left = maxf(time_left, incoming.time_left)


## Called every physics frame while active. Must count time_left down.
func tick(_target: Node, delta: float) -> void:
	time_left -= delta


## Called once when the effect ends or is cleared.
func on_removed(_target: Node) -> void:
	pass


## Short text shown above the target, e.g. "Burn x3".
func label() -> String:
	return ""


## Movement speed multiplier while active (1 = unaffected, 0 = can't move).
func speed_factor() -> float:
	return 1.0


## True if the target can't use moves while this is active (e.g. Stun).
func prevents_actions() -> bool:
	return false


## True if the target can't use skills while this is active (e.g. Silence).
## Combos still work.
func prevents_skills() -> bool:
	return false


## Stack count (effects without stacks count as 1).
func stack_count() -> int:
	return 1
