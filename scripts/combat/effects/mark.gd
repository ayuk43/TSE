class_name Mark
extends StatusEffect
## A harmless mark that other moves look for (Vesper's Grip stacks, Lumi's
## Spirit Mark). New marks add a stack (up to max_stacks) and refresh the time.

var stacks: int = 1
var max_stacks: int = 1
var text: String = "Marked"


func _init(p_source: Node3D = null, p_id: StringName = &"mark", p_text: String = "Marked", p_duration: float = 3.0, p_max_stacks: int = 1) -> void:
	id = p_id
	source = p_source
	text = p_text
	time_left = p_duration
	max_stacks = p_max_stacks


func merge(incoming: StatusEffect) -> void:
	super(incoming)
	stacks = mini(stacks + 1, max_stacks)


func stack_count() -> int:
	return stacks


func label() -> String:
	return text if max_stacks <= 1 else "%s x%d" % [text, stacks]
