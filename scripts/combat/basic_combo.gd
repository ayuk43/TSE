class_name BasicCombo
extends Node
## The three-hit basic combo on left click. It only handles TIMING; the owner
## listens to `hit_frame` and decides what each hit does.
##
## How it flows:
##   click -> swing 1 starts -> after windup_time the hit lands (hit_frame 0)
##   click again during a swing -> remembered, swing 2 starts when swing 1 ends
##   click within chain_window after a swing ends -> the next swing starts
##   no click for chain_window, or after swing 3 -> back to swing 1
## Everything runs on timers, so spamming clicks can never get it stuck.

signal swing_started(index: int)  ## 0, 1 or 2 (first, second, finisher).
signal hit_frame(index: int)      ## The moment the swing connects.

@export var windup_time: float = 0.1     ## Press -> hit lands.
@export var swing_time: float = 0.3      ## Whole swing for hits 1 and 2.
@export var finisher_time: float = 0.45  ## Whole swing for hit 3.
@export var chain_window: float = 0.5    ## After a swing, how long a click still continues the chain.

var current_index: int = -1   ## Swing in progress (-1 = none). The animator reads this.
var swing_progress: float = 0.0  ## 0..1 through the current swing.
var next_index: int = 0       ## Which swing the next click starts. The HUD reads this.

var _time: float = 0.0
var _hit_done: bool = false
var _queued: bool = false
var _idle_time: float = 0.0


func press() -> void:
	if is_swinging():
		_queued = true  # Remember it; starts as soon as this swing ends.
	else:
		_start(next_index)


func is_swinging() -> bool:
	return current_index >= 0


## Length of a swing in seconds.
func swing_length(index: int) -> float:
	return finisher_time if index == 2 else swing_time


func _physics_process(delta: float) -> void:
	if not is_swinging():
		_idle_time += delta
		if _idle_time > chain_window:
			next_index = 0  # Waited too long: the chain starts over.
		return

	_time += delta
	if not _hit_done and _time >= windup_time:
		_hit_done = true
		hit_frame.emit(current_index)
	swing_progress = clampf(_time / swing_length(current_index), 0.0, 1.0)

	if _time >= swing_length(current_index):
		next_index = 0 if current_index == 2 else current_index + 1
		current_index = -1
		swing_progress = 0.0
		_idle_time = 0.0
		if _queued:
			_queued = false
			_start(next_index)


func _start(index: int) -> void:
	current_index = index
	_time = 0.0
	_hit_done = false
	swing_progress = 0.0
	swing_started.emit(index)
