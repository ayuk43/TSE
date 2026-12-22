extends Node
## Plays the Mixamo animations (assets/animations/) on the imported character
## (Model/XBot) and blends smoothly between them.
##
## Every physics frame it picks what the fighter should look like:
##   knocked out -> "dying", a move or combo hit -> its attack clip,
##   blocking -> "block", in the air -> "jump", just landed -> "land",
##   moving -> "walk" or "run", else "idle".
## Attack clips are timed so their strike frame lands exactly when the game's
## hit lands (see the `strike` times in CLIPS). Gameplay never waits for an
## animation: the animation follows the gameplay timing.
##
## To use a new Mixamo animation: put the .fbx in assets/animations/<folder>/,
## add a line to CLIPS, and point a state at it in ACTION_CLIPS.
## Combo hits are not in CLIPS: each hit in data/combos.tres becomes its own
## trimmed clip (named after the hit) when the game starts.

@export var model_path: NodePath = ^"../XBot"
## Crossfade times (seconds).
@export var blend_attack: float = 0.08
@export var blend_move: float = 0.18
## Running speed (m/s) at which the run clip plays at normal speed
## (measured from the clip: Mixamo's Running covers 3.75 m per 0.63 s loop).
## Like the walk, it is matched to the fighter's real speed and body size.
@export var run_clip_speed: float = 5.92
## Slowest and fastest the run plays (1 = normal).
@export var run_min_playback: float = 0.5
@export var run_max_playback: float = 1.6
## Walking speed (m/s) at which the walk clip plays at normal speed
## (measured from the clip: Mixamo's Walking covers 1.85 m per 1.03 s loop).
## The walk is sped up or slowed down to match the fighter's real speed (and
## body size), so the feet stay planted instead of sliding.
@export var walk_clip_speed: float = 1.79
## Slowest and fastest the walk plays (1 = normal).
@export var walk_min_playback: float = 0.35
@export var walk_max_playback: float = 1.75
## Below this speed (m/s) the fighter walks; above it, runs.
@export var walk_run_threshold: float = 3.0
## Walk/run only switch once the speed is this far (m/s) past the threshold,
## so hovering around it doesn't flicker between the two.
@export var walk_run_margin: float = 0.2
## How long the landing crouch lasts (seconds), and the least time in the air
## that earns one (small hops and steps down don't).
@export var land_time: float = 0.4
@export var land_after_air_time: float = 0.3
## Seconds at the end of each loop that blend back into its first pose, so the
## loop restarts without a snap.
@export var loop_blend_time: float = 0.25

## name: [file, from (s), strike (s), to (s), loop, face forward, keep low]
## from/to cut out the useful part of a clip; strike is the frame that lands
## the blow (-1 for clips without one). Looping clips are cut to exactly
## from..to so they loop smoothly. "face forward" removes any turning from the
## clip so the body always points straight ahead (Mixamo's Running turns
## around while it starts, about 200 degrees over the clip). "keep low" stops
## the hips rising above standing height: the game already lifts the fighter
## when it jumps, so the clip only tucks the legs instead of jumping twice.
const CLIPS: Dictionary = {
	# Running: a ready-made loop of two strides (first and last frames match).
	"run": ["res://assets/animations/locomotion/running.fbx", 0.0, -1.0, 0.6333, true],
	# Walking: a ready-made loop of two steps (its first and last frames match).
	"walk": ["res://assets/animations/locomotion/walking.fbx", 0.0, -1.0, 1.0333, true],
	# Mutant Jumping: crouches (0.5-1.2 s), takes off at 1.22 s, tucks at the
	# top, and lands at 1.87 s. "jump" is the take-off to the landing; "land"
	# is the crouch that soaks up the landing and stands back up.
	"jump": ["res://assets/animations/locomotion/mutant_jumping.fbx", 1.22, -1.0, 1.87, false, false, true],
	"land": ["res://assets/animations/locomotion/mutant_jumping.fbx", 1.87, -1.0, 2.8, false],
	# Dodging: ducks to one side and comes back up (0.0-1.2 s), then the other
	# side (1.2-2.33 s). Used by the dodge (Ctrl + direction).
	"dodge_left": ["res://assets/animations/dodges/dodging.fbx", 0.0, -1.0, 1.2, false],
	"dodge_right": ["res://assets/animations/dodges/dodging.fbx", 1.2, -1.0, 2.33, false],
	"block": ["res://assets/animations/defense/block.fbx", 0.0, -1.0, 2.87, true],
	"dying": ["res://assets/animations/reactions/dying.fbx", 0.3, -1.0, 4.4, false],
	"jab": ["res://assets/animations/attacks/boxing.fbx", 0.1, 0.37, 0.75, false],
	"elbow": ["res://assets/animations/attacks/elbow_punch.fbx", 0.2, 0.53, 0.95, false],
	"hook": ["res://assets/animations/attacks/hook_punch.fbx", 0.55, 0.97, 1.4, false],
	"kick": ["res://assets/animations/attacks/kicking.fbx", 0.9, 1.33, 1.8, false],
	"spin_kick": ["res://assets/animations/attacks/spinning_kick.fbx", 1.1, 1.87, 2.3, false],
	"cartwheel": ["res://assets/animations/acrobatics/ginga_to_cartwheel.fbx", 0.6, 1.37, 2.0, false],
}
## Idle stance: a held frame of the boxing clip until a Fighting Idle is downloaded.
const IDLE_FROM: Array = ["res://assets/animations/attacks/boxing.fbx", 0.05]

## Move poses (Player.start_action) -> clip. Poses not listed keep the
## current locomotion clip (e.g. a dash plays "run" fast).
const ACTION_CLIPS: Dictionary = {
	&"cast": "jab", &"cleave": "spin_kick", &"slam": "hook", &"spin": "spin_kick",
	&"guard": "block", &"dive": "jump",
	# Shared combat actions (scripts/combat/combat_actions.gd).
	&"dodge_left": "dodge_left", &"dodge_right": "dodge_right",
	&"lunge_strike": "elbow", &"launcher": "kick", &"aerial": "spin_kick", &"dive_kick": "kick",
}
## How far into a move its strike happens, as a fraction of the move's length.
const ACTION_STRIKE_AT: float = 0.4

const LIBRARY: StringName = &"fighter"

var _player: Player
var _anim: AnimationPlayer
var _current: String = ""
# The attack clip being played: timing so its strike lines up with the hit.
var _shot_clip: String = ""
var _shot_elapsed: float = 0.0
var _shot_strike_time: float = 0.0  # Game seconds until the hit lands.
var _shot_length: float = 0.0       # Game seconds the whole move lasts.
var _air_time: float = 0.0   # Seconds since the fighter left the ground.
var _land_left: float = 0.0  # Seconds of landing crouch still to play.
# Combo hit clips, same layout as CLIPS: name -> [file, 0, strike, length, false].
var _combo_clips: Dictionary = {}


func _ready() -> void:
	_player = owner as Player
	if not _player.is_node_ready():
		await _player.ready  # The Player sets up its combo etc. after its children.
	var model: Node = get_node_or_null(model_path)
	if model == null:
		return
	_anim = model.find_children("*", "AnimationPlayer", true, false)[0]
	_anim.add_animation_library(LIBRARY, _build_library())
	_player.combo.hit_started.connect(_on_hit_started)
	_player.action_started.connect(_on_action_started)
	_play("idle", 0.0)


## True when the character model and its animations are in use.
func is_active() -> bool:
	return _anim != null


func _physics_process(delta: float) -> void:
	if _anim == null:
		return
	if _player.is_knocked_out:
		_shot_clip = ""
		_play("dying", blend_move)
		return
	var airborne: bool = not _player.is_on_floor() or _player.flight_time_left > 0.0
	if airborne:
		_air_time += delta
		_land_left = 0.0
	else:
		if _air_time >= land_after_air_time and _has_clip("land"):
			_land_left = land_time
		_air_time = 0.0
		_land_left = maxf(_land_left - delta, 0.0)
	if _shot_clip != "":
		_update_shot(delta)
		if _shot_clip != "":
			return
	if _player.is_blocking:
		_play("block", blend_attack)
	elif airborne:
		if _current != "jump":
			_play("jump", blend_attack)
			_anim.speed_scale = _jump_playback()
	elif _land_left > 0.0 and _player.horizontal_speed() < walk_run_threshold:
		if _current != "land":
			_play("land", blend_attack)
			_anim.speed_scale = (CLIPS["land"][3] - CLIPS["land"][1]) / land_time
	elif _player.horizontal_speed() > _run_from() and _has_clip("run"):
		_play("run", blend_move)
		var run_stride: float = run_clip_speed * _body_scale()
		_anim.speed_scale = clampf(_player.horizontal_speed() / run_stride, run_min_playback, run_max_playback)
	elif _player.horizontal_speed() > 0.3 and _has_clip("walk"):
		_play("walk", blend_move)
		# A bigger body takes longer steps, so it plays the walk slower.
		var stride_speed: float = walk_clip_speed * _body_scale()
		_anim.speed_scale = clampf(_player.horizontal_speed() / stride_speed, walk_min_playback, walk_max_playback)
	else:
		_play("idle", blend_move)


## Speed above which the fighter runs. Slightly higher while walking and lower
## while running, so the two don't flicker back and forth.
func _run_from() -> float:
	return walk_run_threshold + (walk_run_margin if _current != "run" else -walk_run_margin)


## Plays the jump so the legs reach the landing pose as the fighter comes back
## down (a jump's time in the air = 2 x upward speed / gravity).
func _jump_playback() -> float:
	var clip_air: float = CLIPS["jump"][3] - CLIPS["jump"][1]
	var rise: float = _player.velocity.y
	if rise <= 0.5:
		return 1.0  # Walked off a ledge: just play it.
	var air: float = 2.0 * rise / _player.get_gravity().length()
	return clampf(clip_air / air, 0.4, 1.5)


## How big the model is drawn (fighter size, Titan's Awakening...).
func _body_scale() -> float:
	var model := get_parent() as Node3D
	return model.scale.x if model else 1.0


## A combo hit started: play its trimmed clip, blending in over the library's
## crossfade time, timed so the clip's strike lands with the game's hit.
func _on_hit_started(hit: ComboHit) -> void:
	if not _has_clip(hit.name):
		return
	var combo: BasicCombo = _player.combo
	_start_shot(hit.name, combo.windup(), combo.swing_length(), combo.library.crossfade)


func _on_action_started(pose: StringName, seconds: float) -> void:
	if ACTION_CLIPS.has(pose):
		_start_shot(ACTION_CLIPS[pose], seconds * ACTION_STRIKE_AT, seconds)
	elif pose == &"dash" and _has_clip("run"):
		_shot_clip = ""
		_play("run", blend_attack)
		_anim.speed_scale = 2.0


## Starts an attack clip timed so its strike frame lands `strike_time` seconds
## from now, and the clip ends when the move ends (`length` seconds).
func _start_shot(clip: String, strike_time: float, length: float, blend: float = -1.0) -> void:
	_shot_clip = clip
	_shot_elapsed = 0.0
	_shot_strike_time = maxf(strike_time, 0.01)
	_shot_length = maxf(length, _shot_strike_time + 0.05)
	_current = ""  # Restart even if the same clip is already playing.
	_play(clip, blend if blend >= 0.0 else blend_attack)
	_update_shot(0.0)


## Speeds the clip up or down so it reaches its strike frame on time, then
## plays the recovery over the rest of the move.
func _update_shot(delta: float) -> void:
	_shot_elapsed += delta
	var c: Array = _info(_shot_clip)
	var from: float = c[1]
	var strike: float = c[2] if c[2] >= 0.0 else lerpf(c[1], c[3], 0.5)
	var to: float = c[3]
	if _shot_elapsed < _shot_strike_time:
		_anim.speed_scale = (strike - from) / _shot_strike_time
	else:
		_anim.speed_scale = (to - strike) / maxf(_shot_length - _shot_strike_time, 0.01)
	if _shot_elapsed >= _shot_length:
		_shot_clip = ""


## True if this clip's file exists and was loaded.
func _has_clip(clip: String) -> bool:
	return _anim.get_animation_library(LIBRARY).has_animation(clip)


func _play(clip: String, blend: float) -> void:
	if clip == _current:
		return
	_current = clip
	_anim.speed_scale = 1.0
	_anim.play(LIBRARY + "/" + clip, blend)
	var c: Array = _info(clip)
	if not c.is_empty() and not c[4]:
		_anim.seek(c[1], true)  # One-shots start at `from` (loops are already cut).


## A clip's line from CLIPS, or from the combo hits ([] if neither).
func _info(clip: String) -> Array:
	if CLIPS.has(clip):
		return CLIPS[clip]
	return _combo_clips.get(clip, [])


# ---------------------------------------------------------------- loading

## Loads every clip from its .fbx, trims it to from..to, and pins the hips in
## place (the game moves the fighter, not the animation).
func _build_library() -> AnimationLibrary:
	var library := AnimationLibrary.new()
	for name: String in CLIPS:
		var c: Array = CLIPS[name]
		if not ResourceLoader.exists(c[0]):
			continue  # Not downloaded yet (e.g. running.fbx): that state falls back.
		var source: Animation = _load_clip(c[0])
		if source == null:
			continue
		var clip: Animation
		if c[4]:
			clip = _cut_loop(source, c[1], minf(c[3], source.length))
		else:
			clip = source.duplicate(true)
			clip.length = minf(c[3], source.length)
		clip.loop_mode = Animation.LOOP_LINEAR if c[4] else Animation.LOOP_NONE
		if c.size() > 5 and c[5]:
			_face_forward(clip)
		var travel := Vector3.ZERO  # Walk/run: the clip's average forward speed.
		if c[4]:
			travel = _hips_travel(source, c[1], minf(c[3], source.length))
		_pin_hips(clip, c.size() > 6 and c[6], travel)
		library.add_animation(name, clip)
	_add_combo_clips(library)
	var stance: Animation = _load_clip(IDLE_FROM[0])
	if stance:
		library.add_animation("idle", _held_frame(stance, IDLE_FROM[1]))
	return library


## One trimmed clip per combo hit: only start..end of the hit's animation.
func _add_combo_clips(library: AnimationLibrary) -> void:
	var combos: ComboLibrary = _player.combo.library
	if combos == null:
		return
	var sources: Dictionary = {}  # Each .fbx is loaded once, however many hits use it.
	for hit: ComboHit in combos.hits:
		if hit == null or hit.name == &"" or library.has_animation(hit.name):
			continue
		if not sources.has(hit.animation):
			sources[hit.animation] = _load_clip(hit.animation) if ResourceLoader.exists(hit.animation) else null
		var source: Animation = sources[hit.animation]
		if source == null:
			push_warning("Combo hit '%s': animation not found: %s" % [hit.name, hit.animation])
			continue
		var start: float = clampf(hit.start, 0.0, source.length)
		var end: float = clampf(hit.end, start + 0.05, source.length)
		var clip: Animation = _trim(source, start, end)
		_pin_hips(clip)
		library.add_animation(hit.name, clip)
		_combo_clips[String(hit.name)] = [hit.animation, 0.0, clampf(hit.strike, start, end) - start, end - start, false]


## A NEW animation holding only start..end of `source`, moved to begin at 0:
## every key inside the window is copied, plus the exact pose at both edges.
## `source` itself is not changed.
func _trim(source: Animation, start: float, end: float) -> Animation:
	var clip := Animation.new()
	clip.length = end - start
	clip.loop_mode = Animation.LOOP_NONE
	for i in source.get_track_count():
		var type: int = source.track_get_type(i)
		if type != Animation.TYPE_POSITION_3D and type != Animation.TYPE_ROTATION_3D and type != Animation.TYPE_SCALE_3D:
			continue
		var t: int = clip.add_track(type)
		clip.track_set_path(t, source.track_get_path(i))
		_insert_sampled(clip, t, source, i, type, 0.0, start)
		for k in source.track_get_key_count(i):
			var time: float = source.track_get_key_time(i, k)
			if time > start + 0.0001 and time < end - 0.0001:
				clip.track_insert_key(t, time - start, source.track_get_key_value(i, k))
		_insert_sampled(clip, t, source, i, type, end - start, end)
	return clip


func _load_clip(path: String) -> Animation:
	var scene := load(path) as PackedScene
	if scene == null:
		push_warning("Animation file missing: %s" % path)
		return null
	var root: Node = scene.instantiate()
	var player: AnimationPlayer = root.find_children("*", "AnimationPlayer", true, false)[0]
	var anim: Animation = player.get_animation("mixamo_com")
	root.free()
	return anim


## A new clip holding only from..to of `source`, starting at 0. Over the last
## `loop_blend_time` seconds it blends into the pose just before `from`, so the
## loop ends exactly where it starts, with no jump.
func _cut_loop(source: Animation, from: float, to: float) -> Animation:
	var cut := Animation.new()
	cut.length = to - from
	# Never more than a quarter of the loop, and it needs clip time before `from`.
	var blend: float = minf(minf(loop_blend_time, (to - from) * 0.25), from)
	var step: float = 1.0 / 30.0
	for i in source.get_track_count():
		var type: int = source.track_get_type(i)
		if type != Animation.TYPE_POSITION_3D and type != Animation.TYPE_ROTATION_3D and type != Animation.TYPE_SCALE_3D:
			continue
		var t: int = cut.add_track(type)
		cut.track_set_path(t, source.track_get_path(i))
		var time: float = 0.0
		while time < cut.length - 0.001:
			var w: float = 0.0
			if blend > 0.0 and time > cut.length - blend:
				w = smoothstep(0.0, 1.0, (time - (cut.length - blend)) / blend)
			_insert_blended(cut, t, source, i, type, time, from + time, from + time - cut.length, w)
			time += step
		_insert_sampled(cut, t, source, i, type, cut.length, from)  # Close the loop.
	return cut


## Inserts a key that is `w` of the way from source pose at time a to time b.
func _insert_blended(dest: Animation, dest_track: int, source: Animation, source_track: int, type: int, at: float, a: float, b: float, w: float) -> void:
	if w <= 0.0:
		_insert_sampled(dest, dest_track, source, source_track, type, at, a)
		return
	match type:
		Animation.TYPE_POSITION_3D:
			dest.position_track_insert_key(dest_track, at, source.position_track_interpolate(source_track, a).lerp(source.position_track_interpolate(source_track, b), w))
		Animation.TYPE_ROTATION_3D:
			dest.rotation_track_insert_key(dest_track, at, source.rotation_track_interpolate(source_track, a).slerp(source.rotation_track_interpolate(source_track, b), w))
		Animation.TYPE_SCALE_3D:
			dest.scale_track_insert_key(dest_track, at, source.scale_track_interpolate(source_track, a).lerp(source.scale_track_interpolate(source_track, b), w))


func _insert_sampled(dest: Animation, dest_track: int, source: Animation, source_track: int, type: int, at: float, sample_time: float) -> void:
	match type:
		Animation.TYPE_POSITION_3D:
			dest.position_track_insert_key(dest_track, at, source.position_track_interpolate(source_track, sample_time))
		Animation.TYPE_ROTATION_3D:
			dest.rotation_track_insert_key(dest_track, at, source.rotation_track_interpolate(source_track, sample_time))
		Animation.TYPE_SCALE_3D:
			dest.scale_track_insert_key(dest_track, at, source.scale_track_interpolate(source_track, sample_time))


## Keeps the whole body pointing straight ahead: removes the hips' turning
## (yaw) on every key, keeping their tilt and sway.
func _face_forward(clip: Animation) -> void:
	var track: int = clip.find_track(^"Skeleton3D:mixamorig_Hips", Animation.TYPE_ROTATION_3D)
	if track < 0:
		return
	for i in clip.track_get_key_count(track):
		var q: Quaternion = clip.track_get_key_value(track, i)
		var forward: Vector3 = Basis(q) * Vector3.BACK  # The direction the hips face (+Z).
		var yaw: float = atan2(forward.x, forward.z)
		clip.track_set_key_value(track, i, Quaternion(Vector3.UP, -yaw) * q)


## Keeps the hips over the fighter's collision body: removes forward/sideways
## travel from the clip but keeps the up/down motion (crouches, falls). With
## `keep_low`, the hips also never go above their height at the clip's start.
## Walk and run loops pass their average `travel` (m/s): only that steady part
## is removed, so the small surge of each step stays (the body slows a little
## as each foot lands). Removing the surge too would make planted feet slide.
func _pin_hips(clip: Animation, keep_low: bool = false, travel: Vector3 = Vector3.ZERO) -> void:
	var track: int = clip.find_track(^"Skeleton3D:mixamorig_Hips", Animation.TYPE_POSITION_3D)
	if track < 0 or clip.track_get_key_count(track) == 0:
		return
	var first: Vector3 = clip.track_get_key_value(track, 0)
	for i in clip.track_get_key_count(track):
		var v: Vector3 = clip.track_get_key_value(track, i)
		var y: float = minf(v.y, first.y) if keep_low else v.y
		if travel == Vector3.ZERO:
			clip.track_set_key_value(track, i, Vector3(first.x, y, first.z))
			continue
		# The loop's closing key is the first pose again (time 0 of the next loop).
		var t: float = clip.track_get_key_time(track, i)
		if t >= clip.length - 0.0001:
			t = 0.0
		var surge: Vector3 = v - first - travel * t
		clip.track_set_key_value(track, i, Vector3(first.x + surge.x, y, first.z + surge.z))


## Average sideways/forward speed of the hips between `from` and `to` (m/s).
func _hips_travel(source: Animation, from: float, to: float) -> Vector3:
	var track: int = source.find_track(^"Skeleton3D:mixamorig_Hips", Animation.TYPE_POSITION_3D)
	if track < 0 or to <= from:
		return Vector3.ZERO
	var d: Vector3 = source.position_track_interpolate(track, to) - source.position_track_interpolate(track, from)
	return Vector3(d.x, 0.0, d.z) / (to - from)


## A one-frame looping clip: the source's pose at `time` (used as the idle stance).
func _held_frame(source: Animation, time: float) -> Animation:
	var held := Animation.new()
	held.length = 1.0
	held.loop_mode = Animation.LOOP_LINEAR
	for i in source.get_track_count():
		var type: int = source.track_get_type(i)
		var t: int = held.add_track(type)
		held.track_set_path(t, source.track_get_path(i))
		match type:
			Animation.TYPE_POSITION_3D:
				held.position_track_insert_key(t, 0.0, source.position_track_interpolate(i, time))
			Animation.TYPE_ROTATION_3D:
				held.rotation_track_insert_key(t, 0.0, source.rotation_track_interpolate(i, time))
			Animation.TYPE_SCALE_3D:
				held.scale_track_insert_key(t, 0.0, source.scale_track_interpolate(i, time))
	_pin_hips(held)
	return held
