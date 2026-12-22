class_name RideMove
extends ElementMove
## A movement ability you ride for as long as you hold its key (Shift): you
## glide forward, steer with WASD, and climb up into the air while a track
## (ice, or a ridge of stone) builds under your feet. Let go and the ride ends;
## the track stays for a while, so you can stand and run on it, then it melts
## or sinks away. Ice Slide and Earth Surf extend this.
##
## Override: _ride_numbers(), _build_segment(), and optionally _on_ride_start(),
## _while_riding(), _on_ride_end().

## How long one track piece is (metres along the path).
const SEGMENT_LENGTH: float = 0.7
## How fast the heading turns toward the WASD direction (radians a second).
const TURN_SPEED: float = 3.2
## A quick tap still rides this long.
const MIN_TIME: float = 0.35
## How long a bot holds the key.
const BOT_HOLD: Vector2 = Vector2(0.7, 1.4)

var _riding: bool = false
var _time: float = 0.0
var _heading: Vector3 = Vector3.FORWARD
var _start_height: float = 0.0
var _last_mark: Vector3
var _bot_hold: float = 0.0
var _already_hit: Array[Node3D] = []
var _track: Array[Node3D] = []


## The ride's numbers: {speed, max_time, rise_speed, max_height, track_life}.
func _ride_numbers() -> Dictionary:
	return {speed = 10.0, max_time = 2.0, rise_speed = 1.5, max_height = 3.0, track_life = 4.0}


func _perform() -> void:
	var n: Dictionary = _ride_numbers()
	var direction: Vector3 = fighter.input_direction()
	if direction == Vector3.ZERO:
		direction = fighter.aim_direction()
	_heading = Vector3(direction.x, 0.0, direction.z).normalized()
	fighter.face(_heading)
	fighter.start_action(n.max_time, _pose(), 1.0, true)
	fighter.flight_time_left = 0.0
	_time = 0.0
	_start_height = fighter.global_position.y
	_last_mark = fighter.global_position
	_bot_hold = randf_range(BOT_HOLD.x, BOT_HOLD.y)
	_already_hit.clear()
	_riding = true
	_on_ride_start()


func _physics_process(delta: float) -> void:
	if not _riding:
		return
	var n: Dictionary = _ride_numbers()
	_time += delta
	if (not _still_held() and _time >= MIN_TIME) or _time >= n.max_time or not fighter.can_act() or fighter.is_knocked_out:
		_finish()
		return
	# Steer: the heading turns smoothly toward the WASD direction.
	var wanted: Vector3 = fighter.input_direction()
	if wanted != Vector3.ZERO:
		var angle: float = _heading.signed_angle_to(wanted, Vector3.UP)
		_heading = _heading.rotated(Vector3.UP, clampf(angle, -TURN_SPEED * delta, TURN_SPEED * delta)).normalized()
		fighter.face(_heading)
	# Climb until the top height, then glide level (not while pushing against
	# a wall: the track would go straight up it).
	var climb: float = n.rise_speed if fighter.global_position.y < _start_height + n.max_height else 0.0
	if fighter.is_on_wall():
		climb = 0.0
	fighter.velocity = _heading * n.speed + Vector3.UP * climb
	fighter.move_and_slide()
	var here: Vector3 = fighter.global_position
	if here.distance_to(_last_mark) >= SEGMENT_LENGTH:
		_lay(_last_mark, here)
		_last_mark = here
	_while_riding(delta)


## True while the player holds the key (bots hold it for a moment).
func _still_held() -> bool:
	if fighter.controller:
		return _time < _bot_hold
	return Input.is_action_pressed(ACTIONS[slot])


func _finish() -> void:
	_riding = false
	var here: Vector3 = fighter.global_position
	_lay(_last_mark, here)
	# A short flat landing ahead, so you come to a stop on the track.
	_lay(here, here + _heading * 1.6)
	fighter.end_action()
	fighter.velocity = _heading * 2.0  # Glide to a stop.
	_on_ride_end()


## Places one track piece from `a` to `b` (the fighter's feet) and removes it
## after track_life seconds.
func _lay(a: Vector3, b: Vector3) -> void:
	if a.distance_to(b) < 0.05:
		return
	var piece: Node3D = _build_segment(a, b, _ground_height(b))
	if piece == null:
		return
	_track.append(piece)
	var life: float = _ride_numbers().track_life
	piece.get_tree().create_timer(life, false).timeout.connect(_remove_segment.bind(piece))


## A solid, sloped slab from `a` to `b` whose top is at the feet. `thickness`
## goes downward. Returns the body; add the look as `visual`.
func _slab(a: Vector3, b: Vector3, width: float, thickness: float, visual: MeshInstance3D) -> StaticBody3D:
	var along: Vector3 = b - a
	var length: float = along.length() + 0.15  # A little overlap so there are no gaps.
	var body := StaticBody3D.new()
	body.collision_layer = 1  # World: fighters stand on it, projectiles hit it.
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, thickness, length)
	shape.shape = box
	body.add_child(shape)
	var mesh := BoxMesh.new()
	mesh.size = box.size
	visual.mesh = mesh
	body.add_child(visual)
	fighter.get_tree().current_scene.add_child(body)
	var up_axis: Vector3 = Vector3.UP
	var basis := Basis.looking_at(along.normalized(), up_axis)
	body.global_transform = Transform3D(basis, (a + b) * 0.5)
	body.global_position -= basis.y * (thickness * 0.5 + 0.02)
	return body


## Height of the ground under `point` (the arena floor if nothing is found).
func _ground_height(point: Vector3) -> float:
	var space := fighter.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.1, point + Vector3.DOWN * 30.0, 1 | 16)
	var exclude: Array[RID] = []
	for piece in _track:
		if is_instance_valid(piece) and piece is CollisionObject3D:
			exclude.append((piece as CollisionObject3D).get_rid())
	query.exclude = exclude
	var hit := space.intersect_ray(query)
	return hit.position.y if not hit.is_empty() else _start_height


## Targets touched now that weren't hit yet on this ride.
func new_targets_touching(radius: float) -> Array[Node3D]:
	var found: Array[Node3D] = []
	var chest: Vector3 = fighter.global_position + Vector3.UP * 1.0
	for target: Node3D in Melee.find_targets(fighter, chest, radius, chest):
		if target in _already_hit:
			continue
		_already_hit.append(target)
		found.append(target)
	return found


func _remove_segment(piece: Node3D) -> void:
	_track.erase(piece)
	if is_instance_valid(piece):
		_take_down(piece)


## How a track piece goes away (melts, sinks...). Default: it just vanishes.
func _take_down(piece: Node3D) -> void:
	piece.queue_free()


func _pose() -> StringName:
	return &"dash"


func _build_segment(_a: Vector3, _b: Vector3, _ground: float) -> Node3D:
	return null


func _on_ride_start() -> void:
	pass


func _while_riding(_delta: float) -> void:
	pass


func _on_ride_end() -> void:
	pass


func status_text() -> String:
	return move_name if _riding else ""
