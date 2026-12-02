class_name Cooldowns
extends Node
## Cooldown timers for a fighter's move slots, by name (e.g. &"skill_1").
## A slot that was never started counts as ready.

var _left: Dictionary = {}   # slot -> seconds remaining
var _total: Dictionary = {}  # slot -> seconds it was started with


func start(slot: StringName, seconds: float) -> void:
	_left[slot] = seconds
	_total[slot] = maxf(seconds, 0.001)


func is_ready(slot: StringName) -> bool:
	return _left.get(slot, 0.0) <= 0.0


func time_left(slot: StringName) -> float:
	return _left.get(slot, 0.0)


## 0 = ready, 1 = just started. Handy for HUD bars.
func fraction_left(slot: StringName) -> float:
	return _left.get(slot, 0.0) / _total.get(slot, 1.0)


## Every slot ready again (e.g. after switching fighters).
func clear() -> void:
	_left.clear()
	_total.clear()


func _physics_process(delta: float) -> void:
	for slot: StringName in _left:
		_left[slot] = maxf(_left[slot] - delta, 0.0)
