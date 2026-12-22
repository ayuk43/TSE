class_name Puppeted
extends StatusEffect
## The target's body is controlled by someone else (Vesper's Puppet Master):
## it can't act, and the controller walks it around. A human player can mash
## Jump or Attack to break free a little sooner.

var _presses: int = 0
var _broke_free: bool = false


func _init(p_source: Node3D = null, p_duration: float = 2.5) -> void:
	id = &"puppeted"
	source = p_source
	time_left = p_duration


func tick(target: Node, delta: float) -> void:
	time_left -= delta
	if _broke_free:
		return
	var human: bool = target is Player and (target as Player).controller == null
	var mashed: bool = false
	if human:
		mashed = Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("basic_attack")
	else:
		mashed = randf() < delta * 3.0  # Bots struggle too.
	if mashed:
		_presses += 1
		if _presses >= 6:
			_broke_free = true
			time_left = maxf(time_left - 0.5, 0.0)


func prevents_actions() -> bool:
	return true


func speed_factor() -> float:
	return 0.0


func label() -> String:
	return "Puppeted"
