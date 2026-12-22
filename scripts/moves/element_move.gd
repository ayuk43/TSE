class_name ElementMove
extends Move
## Base for the elemental moves (abilities/<element>/). Every number comes from
## data/balance.tres, so a move only says WHAT happens; nums() gives HOW MUCH.

## What the HUD icon draws for this move (see scripts/ui/ability_icon.gd).
@export var icon: StringName = &"orb"


func setup(owner_fighter: Player) -> void:
	super(owner_fighter)
	if slot == Slot.ULTIMATE and fighter.balance:
		energy_cost = fighter.balance.ultimate_energy


## This fighter's numbers (FireBalance, WaterBalance, EarthBalance or AirBalance).
func nums() -> Resource:
	return fighter.element_balance()


## Cooldown from the balance file (override _cooldown_seconds in each move).
func get_cooldown() -> float:
	return _cooldown_seconds()


func _cooldown_seconds() -> float:
	return cooldown


## Shown on the HUD icon (the ultimate shows energy instead).
func cooldown_fraction() -> float:
	if slot == Slot.ULTIMATE:
		return 0.0
	return fighter.cooldowns.fraction_left(slot_id())
