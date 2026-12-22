class_name BasicCombo
extends Node
## Runs the fighter's combos (data/combos.tres). It only handles TIMING; the
## fighter's basic attack listens to `hit_frame` and decides what each hit does,
## and the animator plays each hit's trimmed clip.
##
## How it flows:
##   press a combo's button -> its first hit starts
##   press the SAME button again in the last `input_window` seconds of a hit
##     -> that hit's Next Hit starts as soon as this one ends
##   no press in that window (or the last hit ends) -> back to idle
##   pressing too early does nothing; just press again near the end
## Everything runs on timers, so spamming buttons can never get it stuck.

## A hit started (`index` 0 = first, 1 = a middle hit, 2 = the last hit / finisher).
signal swing_started(index: int)
## The moment the hit connects (same `index` as above).
signal hit_frame(index: int)
## A hit started: which one, from the combo library. The animator listens.
signal hit_started(hit: ComboHit)

const DEFAULT_LIBRARY: String = "res://data/combos.tres"

## Every combo and hit. Leave empty to use data/combos.tres.
@export var library: ComboLibrary

## Multiplies the combo's speed (set by the fighter's basic attack; Hayate's is faster).
var speed: float = 1.0
## Hit in progress as 0 / 1 / 2 (first / middle / last), -1 = none.
var current_index: int = -1
var swing_progress: float = 0.0  ## 0..1 through the current hit.
var next_index: int = 0          ## 0 when idle (the next press starts a combo).
var current_hit: ComboHit = null
var current_combo: ComboChain = null
var hit_number: int = 0          ## 1, 2, 3... within the current combo.

var _time: float = 0.0
var _hit_done: bool = false
var _queued: bool = false


func _ready() -> void:
	if library == null:
		library = load(DEFAULT_LIBRARY) as ComboLibrary


## The combo button `action` was pressed.
func press_action(action: StringName) -> void:
	if library == null:
		return
	if not is_swinging():
		var chain: ComboChain = library.combo_for_action(action)
		if chain:
			_start(chain, library.get_hit(chain.first_hit), 1)
		return
	# Mid-hit: only this combo's own button, only near the end, only if there is a next hit.
	if action != current_combo.input_action or current_hit.next_hit == &"":
		return
	if time_left() <= library.input_window:
		_queued = true


## Old entry point (left click): the combo on basic_attack.
func press() -> void:
	press_action(&"basic_attack")


## Stops any combo at once (e.g. when knocked out).
func cancel() -> void:
	_stop()


func is_swinging() -> bool:
	return current_hit != null


## True once the current hit's blow has landed (its recovery can be cancelled).
func past_hit_frame() -> bool:
	return is_swinging() and _hit_done


## Seconds until the current hit ends.
func time_left() -> float:
	return maxf(_length() - _time, 0.0) if is_swinging() else 0.0


## Length of the current hit in seconds (the index is ignored; kept for old callers).
func swing_length(_index: int = 0) -> float:
	return _length() if is_swinging() else 0.3


## Seconds from the start of the current hit to the blow landing.
func windup() -> float:
	return current_hit.strike_delay() / speed if is_swinging() else 0.1


## How many hits the current combo has.
func combo_length() -> int:
	return library.hit_count(current_combo) if current_combo else 0


func _length() -> float:
	return maxf(current_hit.length() / speed, 0.05)


func _physics_process(delta: float) -> void:
	if not is_swinging():
		return
	_time += delta
	if not _hit_done and _time >= windup():
		_hit_done = true
		hit_frame.emit(current_index)
	swing_progress = clampf(_time / _length(), 0.0, 1.0)

	if _time >= _length():
		var next: ComboHit = library.get_hit(current_hit.next_hit) if _queued else null
		if next:
			_start(current_combo, next, hit_number + 1)
		else:
			_stop()


func _start(chain: ComboChain, hit: ComboHit, number: int) -> void:
	if hit == null:
		push_warning("Combo '%s' points to a hit that isn't in the library." % chain.name)
		_stop()
		return
	current_combo = chain
	current_hit = hit
	hit_number = number
	current_index = 2 if hit.next_hit == &"" else mini(number - 1, 1)
	next_index = current_index
	_time = 0.0
	_hit_done = false
	_queued = false
	swing_progress = 0.0
	hit_started.emit(hit)
	swing_started.emit(current_index)


func _stop() -> void:
	current_hit = null
	current_combo = null
	current_index = -1
	next_index = 0
	hit_number = 0
	swing_progress = 0.0
	_queued = false
