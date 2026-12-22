class_name Burn
extends StatusEffect
## Fire damage over time. Each stack deals damage_per_second; new stacks add up
## (to max_stacks) and refresh the timer. Damage is dealt once per second.

const TICK: float = 1.0

var damage_per_second: float = 2.0  ## Per stack.
var duration: float = 3.0
var max_stacks: int = 5
var stacks: int = 1

var _since_tick: float = 0.0


func _init(p_source: Node3D = null, p_damage_per_second: float = 2.0, p_duration: float = 3.0, p_max_stacks: int = 5) -> void:
	id = &"burn"
	source = p_source
	damage_per_second = p_damage_per_second
	duration = p_duration
	max_stacks = p_max_stacks
	time_left = duration


var _flames: Node3D = null


## Real flames on whoever is burning, for as long as the burn lasts.
func on_added(target: Node) -> void:
	if target is Node3D:
		_flames = Vfx.flames_on(target as Node3D, Vector3.UP * 0.6, Vector3(0.7, 1.2, 0.7))


func on_removed(_target: Node) -> void:
	Vfx.put_out(_flames)
	_flames = null


func merge(incoming: StatusEffect) -> void:
	var other := incoming as Burn
	stacks = mini(stacks + other.stacks, max_stacks)
	time_left = duration
	source = other.source


func tick(target: Node, delta: float) -> void:
	time_left -= delta
	_since_tick += delta
	if _since_tick >= TICK - 0.001:
		_since_tick -= TICK
		var hit := Hit.new(damage_per_second * stacks * TICK, source if is_instance_valid(source) else null)
		hit.is_damage_over_time = true
		Hit.deliver(target, hit)


func label() -> String:
	return "Burn x%d" % stacks


func stack_count() -> int:
	return stacks
