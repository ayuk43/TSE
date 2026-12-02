class_name Energy
extends Node
## Ultimate energy, 0 to max_energy. Fills from dealing and taking damage
## (the amounts per damage point are in the fighter's FighterStats).

signal changed

@export var max_energy: float = 100.0

var current: float = 0.0


func add(amount: float) -> void:
	if amount <= 0.0:
		return
	current = minf(current + amount, max_energy)
	changed.emit()


func is_full() -> bool:
	return current >= max_energy


## Spends `amount` if there is enough. Returns true if it was spent.
func spend(amount: float) -> bool:
	if current < amount:
		return false
	current -= amount
	changed.emit()
	return true


## Empties the meter if it is full. Returns true if it was spent.
func spend_all() -> bool:
	if not is_full():
		return false
	current = 0.0
	changed.emit()
	return true
