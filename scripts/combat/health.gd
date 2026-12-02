class_name Health
extends Node
## Health for anything that can be hurt (fighters, dummies). Add it as a child
## node named "Health". It only does the numbers; the owner decides what a hit
## or death looks like.

signal changed
signal died

@export var max_health: float = 100.0

var current: float = 0.0
var is_dead: bool:
	get:
		return current <= 0.0


func _ready() -> void:
	current = max_health


## Removes health and returns how much was actually removed.
func take_damage(amount: float) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	var removed: float = minf(amount, current)
	current -= removed
	changed.emit()
	if is_dead:
		died.emit()
	return removed


## Back to full health.
func reset() -> void:
	current = max_health
	changed.emit()


## Brings a dead (or living) target back to `amount` health, e.g. a revive.
func revive_to(amount: float) -> void:
	current = clampf(amount, 1.0, max_health)
	changed.emit()


## Changes the maximum and refills to it (used when a fighter's stats load).
func set_max(value: float) -> void:
	max_health = value
	reset()
