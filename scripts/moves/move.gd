class_name Move
extends Node
## Base for every fighter move. Each move is its own small script that extends
## Move and fills in _perform(). A fighter's eight moves live together in one
## scene (for example scenes/fighters/ryn_moves.tscn); select a move node there
## to tune its numbers in the Inspector.
##
## The Player calls use() when the move's key is pressed. use() checks the
## cooldown, energy and "busy" state, starts the cooldown, then calls _perform().

enum Slot { BASIC, HEAVY, SKILL_1, SKILL_2, SKILL_3, MOVEMENT, ULTIMATE, PASSIVE }

## Input Map action for each slot (the passive has none).
const ACTIONS: Dictionary = {
	Slot.BASIC: &"basic_attack", Slot.HEAVY: &"heavy_attack",
	Slot.SKILL_1: &"skill_1", Slot.SKILL_2: &"skill_2", Slot.SKILL_3: &"skill_3",
	Slot.MOVEMENT: &"movement_skill", Slot.ULTIMATE: &"ultimate", Slot.PASSIVE: &"",
}
## Short key names for the HUD.
const KEY_NAMES: Dictionary = {
	Slot.BASIC: "LMB", Slot.HEAVY: "RMB", Slot.SKILL_1: "Q", Slot.SKILL_2: "E",
	Slot.SKILL_3: "R", Slot.MOVEMENT: "Shift", Slot.ULTIMATE: "F", Slot.PASSIVE: "Passive",
}

@export var slot: Slot = Slot.SKILL_1
@export var move_name: String = ""
@export_multiline var description: String = ""
@export var cooldown: float = 0.0     ## Seconds.
@export var energy_cost: float = 0.0  ## Ultimate energy needed (and spent).

var fighter: Player  ## Set by the Player when the moves are loaded.


func setup(owner_fighter: Player) -> void:
	fighter = owner_fighter


## Cooldown key, e.g. &"skill_1".
func slot_id() -> StringName:
	return StringName(str(Slot.keys()[slot]).to_lower())


func can_use() -> bool:
	return fighter.cooldowns.is_ready(slot_id()) \
		and fighter.energy.current >= energy_cost \
		and not fighter.is_busy() \
		and not fighter.is_blocking \
		and fighter.can_act()


## Called when the key is pressed. Returns true if the move started.
func use() -> bool:
	if not can_use():
		return false
	if cooldown > 0.0:
		fighter.cooldowns.start(slot_id(), cooldown)
	if energy_cost > 0.0:
		fighter.energy.spend(energy_cost)
	_perform()
	return true


## Override in each move: what actually happens.
func _perform() -> void:
	pass


## Base damage with the fighter's bonuses (e.g. passives) applied.
func scaled(base_damage: float) -> float:
	return base_damage * fighter.damage_multiplier()


## A short "Ready" / "3.2s" style status for the HUD.
func hud_status() -> String:
	if energy_cost > 0.0 and fighter.energy.current < energy_cost:
		return "%d%%" % floori(100.0 * fighter.energy.current / energy_cost)
	if not fighter.cooldowns.is_ready(slot_id()):
		return "%.1fs" % fighter.cooldowns.time_left(slot_id())
	return "Ready"


## Waits `seconds` of game time. Returns false if the fighter was knocked out
## meanwhile (so the move can stop).
func wait(seconds: float) -> bool:
	await get_tree().create_timer(seconds, false, true).timeout
	return is_instance_valid(fighter) and not fighter.is_knocked_out
