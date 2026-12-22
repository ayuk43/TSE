class_name EnvoyTuning
extends Resource
## Every number of one sub-element envoy: body, basic combo, and each move.
## Lives inside data/combat_tuning.tres (open it and unfold the envoy).
## Keys: Heavy = F, Q = Q, E = E, R = C, Shift = Shift, Ultimate = R.

@export_group("Body")
@export var max_health: float = 120.0
## Metres per second.
@export var move_speed: float = 6.0

@export_group("Basic combo (J, Z, X: 4 hits)")
## Damage of hits 1-3, and of the 4th hit.
@export var basic_damage: float = 10.0
@export var basic_finisher: float = 15.0
## Push of hits 1-3, and of the 4th hit (m/s).
@export var basic_push: float = 1.0
@export var finisher_push: float = 4.0
## How far the strikes reach (m).
@export var basic_reach: float = 1.4
## One extra number for the combo's special effect (e.g. the 4th hit's heal).
@export var basic_amount: float = 0.0

@export_group("Moves")
@export var heavy: MoveNumbers
@export var q: MoveNumbers
@export var e: MoveNumbers
@export var r: MoveNumbers
@export var shift: MoveNumbers
@export var ultimate: MoveNumbers
@export var passive: MoveNumbers


## The numbers for a move slot (null if none).
func for_slot(slot: Move.Slot) -> MoveNumbers:
	match slot:
		Move.Slot.SKILL_2:
			return heavy
		Move.Slot.SKILL_3:
			return q
		Move.Slot.SKILL_1:
			return e
		Move.Slot.SKILL_4:
			return r
		Move.Slot.MOVEMENT:
			return shift
		Move.Slot.ULTIMATE:
			return ultimate
		Move.Slot.PASSIVE:
			return passive
	return null
