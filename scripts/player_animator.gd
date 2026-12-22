extends Node3D
## Procedural animation for the primitive humanoid under Player/Model.
##
## Every physics frame it builds a "ground" pose (idle breathing blended into a
## walk/run cycle by speed) and an "air" pose (jump tuck blended into a fall
## pose by vertical speed), mixes them, adds a landing crouch, and rotates the
## limb pivots. It only moves visible nodes. The CharacterBody3D and its
## collision shape are never touched, so animation can't push you into the floor.
##
## Rotation directions (the model faces -Z):
##   +X on a hip, shoulder or elbow swings that limb FORWARD.
##   -X on a knee bends the shin BACK.  -X on the torso leans it FORWARD.

@export_group("Walk / Run")
## Metres travelled per full step cycle (one left step + one right step).
@export var stride_length: float = 1.7
@export var leg_swing: float = 0.6       ## Thigh swing at full speed (radians).
@export var knee_lift: float = 1.0       ## Extra knee bend while a leg swings forward.
@export var arm_swing: float = 0.55      ## Arm swing at full speed (radians).
@export var run_lean: float = 0.18       ## Forward torso lean at full speed.
@export var run_bob: float = 0.05        ## How far the hips dip mid-stride (metres).

@export_group("Air / Landing")
@export var landing_crouch: float = 0.6  ## Thigh angle of the deepest landing crouch.
@export var landing_recover_time: float = 0.3  ## Seconds to stand back up.
@export var air_blend_speed: float = 10.0  ## How quickly the air pose takes over.

@export_group("Combo punches")
@export var punch_reach: float = 1.5     ## Arm angle at full extension (1.57 = straight forward).
@export var punch_twist: float = 0.4     ## Torso twist behind each punch (radians).
@export var finisher_lean: float = 0.25  ## Extra forward lean on the third hit.

# Thigh and shin pivots are both 0.42 m apart in player.tscn. Used to keep
# the feet on the floor while crouching.
const LEG_SEGMENT: float = 0.42
const HIPS_REST_HEIGHT: float = 0.92


## One full-body pose. Angles are in radians; drop is in metres.
class Pose:
	var thigh_l: float = 0.0
	var thigh_r: float = 0.0
	var knee_l: float = 0.0
	var knee_r: float = 0.0
	var arm_l: float = 0.0    # Forward/back swing.
	var arm_r: float = 0.0
	var arm_out: float = 0.0  # Raise both arms sideways.
	var elbow: float = 0.0
	var lean: float = 0.0
	var drop: float = 0.0     # Lower the hips by this much.

	func mixed_with(other: Pose, t: float) -> Pose:
		var p := Pose.new()
		p.thigh_l = lerpf(thigh_l, other.thigh_l, t)
		p.thigh_r = lerpf(thigh_r, other.thigh_r, t)
		p.knee_l = lerpf(knee_l, other.knee_l, t)
		p.knee_r = lerpf(knee_r, other.knee_r, t)
		p.arm_l = lerpf(arm_l, other.arm_l, t)
		p.arm_r = lerpf(arm_r, other.arm_r, t)
		p.arm_out = lerpf(arm_out, other.arm_out, t)
		p.elbow = lerpf(elbow, other.elbow, t)
		p.lean = lerpf(lean, other.lean, t)
		p.drop = lerpf(drop, other.drop, t)
		return p


var _step_phase: float = 0.0     # Where we are in the walk cycle (0..TAU).
var _idle_time: float = 0.0
var _air_amount: float = 0.0     # 0 = grounded pose, 1 = air pose.
var _land_amount: float = 0.0    # 1 right after a hard landing, fades to 0.
var _was_on_floor: bool = true
var _last_vertical_speed: float = 0.0

@onready var _player: Player = get_parent() as Player
@onready var _hips: Node3D = $Hips
@onready var _torso: Node3D = $Hips/Torso
@onready var _head: Node3D = $Hips/Torso/Head
@onready var _shoulder_l: Node3D = $Hips/Torso/ShoulderL
@onready var _shoulder_r: Node3D = $Hips/Torso/ShoulderR
@onready var _elbow_l: Node3D = $Hips/Torso/ShoulderL/ElbowL
@onready var _elbow_r: Node3D = $Hips/Torso/ShoulderR/ElbowR
@onready var _hip_l: Node3D = $Hips/HipL
@onready var _hip_r: Node3D = $Hips/HipR
@onready var _knee_l: Node3D = $Hips/HipL/KneeL
@onready var _knee_r: Node3D = $Hips/HipR/KneeR
@onready var _ankle_l: Node3D = $Hips/HipL/KneeL/AnkleL
@onready var _ankle_r: Node3D = $Hips/HipR/KneeR/AnkleR


func _physics_process(delta: float) -> void:
	# The Player's own _physics_process runs before this one (parents go
	# first), so velocity and is_on_floor() are already up to date.
	var velocity: Vector3 = _player.velocity
	var speed: float = Vector2(velocity.x, velocity.z).length()
	var on_floor: bool = _player.is_on_floor()

	_update_landing(on_floor, delta)
	_air_amount = move_toward(_air_amount, 0.0 if on_floor else 1.0, air_blend_speed * delta)

	var run: float = clampf(speed / _player.move_speed, 0.0, 1.0)
	var pose: Pose = _ground_pose(speed, run, delta).mixed_with(_air_pose(velocity.y), _air_amount)
	_apply(pose)
	_apply_punch()
	_apply_action()
	_apply_block(delta)


func _update_landing(on_floor: bool, delta: float) -> void:
	if on_floor and not _was_on_floor:
		# Harder landings crouch deeper. Tiny drops (stepping off an edge) are ignored.
		# A normal jump lands at about 5.5 m/s, which gives impact ~0.8.
		var impact: float = clampf(-_last_vertical_speed / 7.0, 0.0, 1.0)
		if impact > 0.2:
			_land_amount = maxf(_land_amount, impact)
	_was_on_floor = on_floor
	_last_vertical_speed = _player.velocity.y
	_land_amount = move_toward(_land_amount, 0.0, delta / landing_recover_time)


## Idle when run = 0, full run cycle when run = 1, smoothly in between.
func _ground_pose(speed: float, run: float, delta: float) -> Pose:
	_step_phase = fmod(_step_phase + speed / stride_length * TAU * delta, TAU)
	_idle_time += delta
	var swing: float = sin(_step_phase)
	var p := Pose.new()

	# Legs swing opposite each other. A knee bends while its leg comes forward.
	p.thigh_l = swing * leg_swing * run
	p.thigh_r = -p.thigh_l
	p.knee_l = -maxf(0.0, cos(_step_phase)) * knee_lift * run
	p.knee_r = -maxf(0.0, -cos(_step_phase)) * knee_lift * run

	# Arms swing opposite to the leg on the same side.
	p.arm_l = -swing * arm_swing * run
	p.arm_r = -p.arm_l
	p.elbow = 0.2 + 0.6 * run
	p.lean = -run_lean * run
	p.drop = run_bob * run * absf(swing)  # Lowest when the legs are spread.

	# Idle breathing, fading out as you start moving.
	var breathe: float = sin(_idle_time * 2.2) * (1.0 - run)
	p.arm_out = 0.12 + breathe * 0.03
	p.lean += breathe * 0.02
	return p


## Knees tucked while rising, limbs spread while falling.
func _air_pose(vertical_speed: float) -> Pose:
	var rising := Pose.new()
	rising.thigh_l = 0.75
	rising.knee_l = -1.2
	rising.thigh_r = -0.1
	rising.knee_r = -0.6
	rising.arm_l = -0.3
	rising.arm_r = 0.5
	rising.arm_out = 0.45
	rising.elbow = 0.7
	rising.lean = -0.08

	var falling := Pose.new()
	falling.thigh_l = 0.4
	falling.knee_l = -0.5
	falling.thigh_r = 0.15
	falling.knee_r = -0.3
	falling.arm_l = 0.2
	falling.arm_r = 0.2
	falling.arm_out = 0.85
	falling.elbow = 0.3
	falling.lean = 0.05

	# Fully "rising" at +2 m/s, fully "falling" at -2 m/s.
	var t: float = clampf(inverse_lerp(2.0, -2.0, vertical_speed), 0.0, 1.0)
	return rising.mixed_with(falling, t)


func _apply(p: Pose) -> void:
	# Landing crouch: tilt both thighs forward by c and bend both knees back
	# by 2c. The feet then stay straight under the hips, and lowering the hips
	# by 2 * LEG_SEGMENT * (1 - cos c) keeps them exactly on the floor.
	var c: float = landing_crouch * smoothstep(0.0, 1.0, _land_amount)
	var crouch_drop: float = 2.0 * LEG_SEGMENT * (1.0 - cos(c))

	_hips.position.y = HIPS_REST_HEIGHT - p.drop - crouch_drop
	_hip_l.rotation.x = p.thigh_l + c
	_hip_r.rotation.x = p.thigh_r + c
	_knee_l.rotation.x = p.knee_l - 2.0 * c
	_knee_r.rotation.x = p.knee_r - 2.0 * c
	# Undo the thigh + knee tilt at the ankle so the feet stay flat. Otherwise
	# the toes would dip into the floor whenever a knee bends.
	_ankle_l.rotation.x = -(_hip_l.rotation.x + _knee_l.rotation.x)
	_ankle_r.rotation.x = -(_hip_r.rotation.x + _knee_r.rotation.x)

	_torso.rotation.x = p.lean - c * 0.6
	_head.rotation.x = -_torso.rotation.x * 0.6  # Keep eyes roughly level.

	_shoulder_l.rotation.x = p.arm_l
	_shoulder_r.rotation.x = p.arm_r
	_shoulder_l.rotation.z = -(p.arm_out + c * 0.4)  # Left arm raises toward -X.
	_shoulder_r.rotation.z = p.arm_out + c * 0.4
	_elbow_l.rotation.x = p.elbow
	_elbow_r.rotation.x = p.elbow


## Combo punches, layered on top of the walk/run/air pose: hit 1 = right jab,
## hit 2 = left jab, hit 3 = both arms with a forward lean. The arm snaps out by
## the moment the hit lands, then eases back for the rest of the swing.
func _apply_punch() -> void:
	_torso.rotation.y = 0.0
	var combo: BasicCombo = _player.combo
	if not combo.is_swinging():
		return
	var land: float = combo.windup() / combo.swing_length(combo.current_index)  # 0..1 point where it hits
	var t: float = combo.swing_progress
	var amount: float = smoothstep(0.0, land, t) if t < land else 1.0 - smoothstep(land, 1.0, t)

	var right: bool = combo.current_index != 1
	var left: bool = combo.current_index != 0
	if right:
		_shoulder_r.rotation.x = lerpf(_shoulder_r.rotation.x, punch_reach, amount)
		_shoulder_r.rotation.z = lerpf(_shoulder_r.rotation.z, 0.0, amount)
		_elbow_r.rotation.x = lerpf(_elbow_r.rotation.x, 0.1, amount)
	if left:
		_shoulder_l.rotation.x = lerpf(_shoulder_l.rotation.x, punch_reach, amount)
		_shoulder_l.rotation.z = lerpf(_shoulder_l.rotation.z, 0.0, amount)
		_elbow_l.rotation.x = lerpf(_elbow_l.rotation.x, 0.1, amount)
	if right and left:
		_torso.rotation.x -= finisher_lean * amount  # Lean into the finisher.
	else:
		# Twist the punching shoulder forward (+Y turns the right shoulder forward).
		_torso.rotation.y = punch_twist * amount * (1.0 if right else -1.0)


## Poses for moves started with Player.start_action(), layered on top of
## everything else. `amount` rises and falls over the action so poses blend in
## and out smoothly.
func _apply_action() -> void:
	var pose: StringName = _player.action_pose
	if pose == &"":
		return
	var t: float = _player.action_progress
	var amount: float = smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.75, 1.0, t))
	match pose:
		&"cast":  # Right arm thrust forward.
			_reach_arm(_shoulder_r, _elbow_r, 1.5, 0.0, 0.05, amount)
			_torso.rotation.y = 0.3 * amount
		&"cleave":  # Both arms sweep across the body, right to left.
			_reach_arm(_shoulder_r, _elbow_r, 1.3, 0.5, 0.2, amount)
			_reach_arm(_shoulder_l, _elbow_l, 1.3, -0.5, 0.2, amount)
			_torso.rotation.y = lerpf(0.9, -0.9, smoothstep(0.2, 0.6, t)) * amount
		&"slam":  # Arms up, then driven down at the ground.
			var arm_angle: float = lerpf(2.7, 0.7, smoothstep(0.3, 0.6, t))
			_reach_arm(_shoulder_r, _elbow_r, arm_angle, 0.15, 0.2, amount)
			_reach_arm(_shoulder_l, _elbow_l, arm_angle, -0.15, 0.2, amount)
			_torso.rotation.x -= 0.35 * smoothstep(0.3, 0.6, t) * amount
		&"guard":  # Arms spread wide.
			_reach_arm(_shoulder_r, _elbow_r, 0.3, 1.4, 0.3, amount)
			_reach_arm(_shoulder_l, _elbow_l, 0.3, -1.4, 0.3, amount)
		&"dash":  # Low forward lean, arms swept back.
			_torso.rotation.x -= 0.5 * amount
			_reach_arm(_shoulder_r, _elbow_r, -0.8, 0.2, 0.3, amount)
			_reach_arm(_shoulder_l, _elbow_l, -0.8, -0.2, 0.3, amount)
		&"spin":  # A full spin with one leg kicked out (Cyclone Kick, Eye of the Storm).
			_torso.rotation.y = TAU * smoothstep(0.0, 1.0, t)
			_reach_arm(_shoulder_r, _elbow_r, 0.2, 1.3, 0.2, amount)
			_reach_arm(_shoulder_l, _elbow_l, 0.2, -1.3, 0.2, amount)
			_hip_r.rotation.x = lerpf(_hip_r.rotation.x, 1.3, amount)
			_knee_r.rotation.x = lerpf(_knee_r.rotation.x, -0.15, amount)
			_ankle_r.rotation.x = -(_hip_r.rotation.x + _knee_r.rotation.x)
		&"dive":  # Arms raised on the way up, knees tucked.
			_reach_arm(_shoulder_r, _elbow_r, 2.8, 0.3, 0.1, amount)
			_reach_arm(_shoulder_l, _elbow_l, 2.8, -0.3, 0.1, amount)
			_hip_l.rotation.x = lerpf(_hip_l.rotation.x, 0.9, amount)
			_hip_r.rotation.x = lerpf(_hip_r.rotation.x, 0.6, amount)
			_knee_l.rotation.x = lerpf(_knee_l.rotation.x, -1.4, amount)
			_knee_r.rotation.x = lerpf(_knee_r.rotation.x, -1.0, amount)
			_ankle_l.rotation.x = -(_hip_l.rotation.x + _knee_l.rotation.x)
			_ankle_r.rotation.x = -(_hip_r.rotation.x + _knee_r.rotation.x)


var _block_amount: float = 0.0


## Ctrl block: forearms raised and crossed in front of the chest.
func _apply_block(delta: float) -> void:
	_block_amount = move_toward(_block_amount, 1.0 if _player.is_blocking else 0.0, delta * 10.0)
	if _block_amount <= 0.0:
		return
	_reach_arm(_shoulder_r, _elbow_r, 1.2, -0.35, 1.7, _block_amount)
	_reach_arm(_shoulder_l, _elbow_l, 1.2, 0.35, 1.7, _block_amount)
	_torso.rotation.x -= 0.12 * _block_amount


## Blends one arm toward a target: forward swing, sideways raise, elbow bend.
## `side`: positive raises the RIGHT arm outward, negative raises the LEFT arm outward.
func _reach_arm(shoulder: Node3D, elbow: Node3D, forward: float, side: float, bend: float, amount: float) -> void:
	shoulder.rotation.x = lerpf(shoulder.rotation.x, forward, amount)
	shoulder.rotation.z = lerpf(shoulder.rotation.z, side, amount)
	elbow.rotation.x = lerpf(elbow.rotation.x, bend, amount)
