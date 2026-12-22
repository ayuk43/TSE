class_name Health
extends Node
## Health for anything that can be hurt (fighters, dummies). Add it as a child
## node named "Health". It only does the numbers; the owner decides what a hit
## or death looks like.

signal changed
signal died

@export var max_health: float = 100.0

var current: float = 0.0
## Extra hit points on top of health, used up first (e.g. Daichi's Bedrock).
var shield: float = 0.0
var is_dead: bool:
	get:
		return current <= 0.0


func _ready() -> void:
	current = max_health


## Removes shield first, then health. Returns the total damage absorbed.
func take_damage(amount: float) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	var from_shield: float = minf(amount, shield)
	shield -= from_shield
	var removed: float = minf(amount - from_shield, current)
	current -= removed
	changed.emit()
	if is_dead:
		died.emit()
	return from_shield + removed


## Adds health (not above max). Returns how much was actually healed.
func heal(amount: float) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	var healed: float = minf(amount, max_health - current)
	current += healed
	changed.emit()
	return healed


## Raises the shield to at least `amount` (shields don't stack up).
func grant_shield(amount: float) -> void:
	shield = maxf(shield, amount)
	changed.emit()


## Back to full health.
func reset() -> void:
	current = max_health
	shield = 0.0
	changed.emit()


## Brings a dead (or living) target back to `amount` health, e.g. a revive.
func revive_to(amount: float) -> void:
	current = clampf(amount, 1.0, max_health)
	changed.emit()


## Changes the maximum and refills to it (used when a fighter's stats load).
func set_max(value: float) -> void:
	max_health = value
	reset()
