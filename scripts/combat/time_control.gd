class_name TimeControl
extends RefCounted
## Slows the whole game for a moment: hit-stop (a near-freeze when a blow lands)
## and slow motion (after a perfect dodge). Both can overlap; the slowest wins.
## Timing uses real time, so a slowed game still returns to normal on time.

static var _stop_until: int = 0     # Time.get_ticks_msec() when hit-stop ends.
static var _stop_scale: float = 1.0
static var _slow_until: int = 0     # ... when slow motion ends.
static var _slow_scale: float = 1.0


## Almost freezes the game for `seconds` (real time).
static func hit_stop(seconds: float, scale: float = 0.05) -> void:
	if seconds <= 0.0:
		return
	_stop_until = maxi(_stop_until, Time.get_ticks_msec() + int(seconds * 1000.0))
	_stop_scale = scale
	_apply_and_wait(seconds)


## Slows the game to `scale` for `seconds` (real time).
static func slow_motion(scale: float, seconds: float) -> void:
	if seconds <= 0.0:
		return
	_slow_until = maxi(_slow_until, Time.get_ticks_msec() + int(seconds * 1000.0))
	_slow_scale = scale
	_apply_and_wait(seconds)


## Back to normal speed at once (e.g. when leaving a match).
static func reset() -> void:
	_stop_until = 0
	_slow_until = 0
	Engine.time_scale = 1.0


static func _apply_and_wait(seconds: float) -> void:
	_apply()
	_wait(seconds)


## Re-checks after `seconds` of real time (a timer that ignores the game speed).
static func _wait(seconds: float) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree:
		tree.create_timer(seconds + 0.005, true, false, true).timeout.connect(_apply)


static func _apply() -> void:
	var now: int = Time.get_ticks_msec()
	var scale: float = 1.0
	if now < _stop_until:
		scale = minf(scale, _stop_scale)
	if now < _slow_until:
		scale = minf(scale, _slow_scale)
	Engine.time_scale = scale
	# A timer can fire a little early: if something is still running, check again.
	var left: int = maxi(_stop_until, _slow_until) - now
	if left > 0:
		_wait(left / 1000.0)
