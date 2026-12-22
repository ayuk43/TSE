class_name ComboLibrary
extends Resource
## Every combo and every hit, in one file (data/combos.tres). Select that file
## in the FileSystem dock to tweak timings in the Inspector.

## Seconds before the end of a hit during which pressing the button again
## continues the combo. Missing it returns to idle.
@export var input_window: float = 0.4
## Seconds each hit blends into the next.
@export var crossfade: float = 0.1
@export var combos: Array[ComboChain] = []
@export var hits: Array[ComboHit] = []


func get_hit(hit_name: StringName) -> ComboHit:
	for hit: ComboHit in hits:
		if hit and hit.name == hit_name:
			return hit
	return null


## The combo started by this input action (null if none).
func combo_for_action(action: StringName) -> ComboChain:
	for chain: ComboChain in combos:
		if chain and chain.input_action == action:
			return chain
	return null


## How many hits a combo has, following Next Hit from its first hit.
func hit_count(chain: ComboChain) -> int:
	var count: int = 0
	var hit: ComboHit = get_hit(chain.first_hit)
	while hit and count < 16:
		count += 1
		hit = get_hit(hit.next_hit)
	return count
