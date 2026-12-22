class_name MoveNumbers
extends Resource
## One envoy move's numbers (inside data/combat_tuning.tres, under the envoy).
## What Reach, Duration and Amount mean depends on the move: the move's
## description in the character menu, and its comment in the envoy's script,
## say which is which.

@export var damage: float = 0.0
## Seconds before it can be used again (the ultimate uses energy instead).
@export var cooldown: float = 0.0
## Range or radius in metres.
@export var reach: float = 0.0
## How long it lasts, in seconds.
@export var duration: float = 0.0
## One extra number (a heal percent, a slow, a count...).
@export var amount: float = 0.0


static func make(p_damage: float, p_cooldown: float, p_reach: float, p_duration: float, p_amount: float) -> MoveNumbers:
	var numbers := MoveNumbers.new()
	numbers.damage = p_damage
	numbers.cooldown = p_cooldown
	numbers.reach = p_reach
	numbers.duration = p_duration
	numbers.amount = p_amount
	return numbers
