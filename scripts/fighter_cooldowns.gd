class_name FighterCooldowns
extends Resource
## One fighter's move cooldowns in seconds. Lives inside data/combat_tuning.tres.

@export var heavy: float = 3.0      ## Right click.
@export var skill_1: float = 4.0    ## Q
@export var skill_2: float = 5.0    ## E
@export var skill_3: float = 7.0    ## R
@export var movement: float = 3.0   ## Shift


## Cooldown for a move slot, or -1 if this table has none for it (basic, ultimate, passive).
func for_slot(slot: Move.Slot) -> float:
	match slot:
		Move.Slot.HEAVY:
			return heavy
		Move.Slot.SKILL_1:
			return skill_1
		Move.Slot.SKILL_2:
			return skill_2
		Move.Slot.SKILL_3:
			return skill_3
		Move.Slot.MOVEMENT:
			return movement
	return -1.0
