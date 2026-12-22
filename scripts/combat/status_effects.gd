class_name StatusEffects
extends Node
## Holds and runs the status effects on one target (add as a child named
## "StatusEffects"). Attacks don't call this directly: they put effects in
## Hit.effects and the target applies them in its receive_hit().

signal changed

var _active: Dictionary = {}  # id -> StatusEffect


func apply(effect: StatusEffect) -> void:
	if _active.has(effect.id):
		_active[effect.id].merge(effect)
	else:
		_active[effect.id] = effect
		effect.on_added(get_parent())
	changed.emit()


## Applies a hit's status effects, plus element rules: water washes off Burn.
## Fighters and dummies call this from receive_hit().
func apply_hit(hit: Hit) -> void:
	if hit.element == CharacterLook.Element.WATER:
		remove(&"burn")
	for effect: StatusEffect in hit.effects:
		apply(effect)


## Ends one effect early (does nothing if it isn't active).
func remove(id: StringName) -> void:
	if not _active.has(id):
		return
	(_active[id] as StatusEffect).on_removed(get_parent())
	_active.erase(id)
	changed.emit()


func has(id: StringName) -> bool:
	return _active.has(id)


## Stacks of an effect (0 if the target doesn't have it).
func stacks(id: StringName) -> int:
	return (_active[id] as StatusEffect).stack_count() if _active.has(id) else 0


func clear() -> void:
	for effect: StatusEffect in _active.values():
		effect.on_removed(get_parent())
	_active.clear()
	changed.emit()


## Combined movement multiplier of all active effects (Slow, Stun...).
func speed_multiplier() -> float:
	var multiplier: float = 1.0
	for effect: StatusEffect in _active.values():
		multiplier *= effect.speed_factor()
	return multiplier


## True while any effect stops the target from acting (e.g. Stun).
func is_stunned() -> bool:
	for effect: StatusEffect in _active.values():
		if effect.prevents_actions():
			return true
	return false


## True while any effect stops the target from using skills (e.g. Silence).
func is_silenced() -> bool:
	for effect: StatusEffect in _active.values():
		if effect.prevents_skills():
			return true
	return false


## e.g. "Burn x3" (several effects are joined with spaces).
func label_text() -> String:
	var parts: Array[String] = []
	for effect: StatusEffect in _active.values():
		parts.append(effect.label())
	return "  ".join(parts)


func _physics_process(delta: float) -> void:
	for id: StringName in _active.keys():
		if not _active.has(id):
			continue  # Cleared by an earlier tick this frame (e.g. the target died).
		var effect: StatusEffect = _active[id]
		effect.tick(get_parent(), delta)
		if _active.has(id) and effect.time_left <= 0.0001:
			effect.on_removed(get_parent())
			_active.erase(id)
			changed.emit()
