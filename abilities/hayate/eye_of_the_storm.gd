extends Move
## Hayate's ultimate (F, costs 100 energy): traps the nearest enemy in front of
## her (within 8 m) in a tornado for 3 s while she strikes from every side:
## 8 hits of 8 damage. It only starts if there is a target, so energy isn't wasted.

@export var damage_per_hit: float = 8.0
@export var hits: int = 8
@export var duration: float = 3.0
@export var search_range: float = 8.0
@export var circle_radius: float = 1.5  ## How far from the target she strikes.

var _target: Node3D = null
var _time: float = 0.0
var _hits_done: int = 0
var _visual: Node3D
var _start: Vector3


func can_use() -> bool:
	return super() and _find_target() != null


func _perform() -> void:
	_target = _find_target()
	_start = fighter.global_position
	_time = 0.0
	_hits_done = 0
	fighter.start_action(duration, &"spin", 0.0, true)  # She is moved by the move.
	var trap := Hit.new(0.0, fighter)
	trap.is_damage_over_time = true
	trap.effects.append(Stun.new(fighter, duration))
	Hit.deliver(_target, trap)
	_visual = _make_tornado(_target.global_position)


func _physics_process(delta: float) -> void:
	if _target == null:
		return
	_time += delta
	if not is_instance_valid(_target):
		_finish()
		return
	var due: int = mini(hits, floori(_time / (duration / hits)) + 1)
	while _hits_done < due:
		_strike()
	if is_instance_valid(_visual):
		_visual.rotate_y(delta * 10.0)
	if _time >= duration:
		_finish()


## Appear on a new side of the target and hit it.
func _strike() -> void:
	var angle: float = _hits_done * TAU * 3.0 / 8.0
	var spot: Vector3 = _target.global_position + Vector3(cos(angle), 0.0, sin(angle)) * circle_radius
	if Leap.fits(fighter, spot):
		fighter.global_position = spot
	fighter.velocity = Vector3.ZERO
	var to_target: Vector3 = _target.global_position - fighter.global_position
	to_target.y = 0.0
	if to_target.length() > 0.01:
		fighter.face(to_target)
	Vfx.beam(fighter, fighter.global_position + Vector3.UP * 1.0, _target.global_position + Vector3.UP * 1.0, 0.1, Vfx.AIR, 0.2)
	Hit.deliver(_target, Hit.new(scaled(damage_per_hit), fighter))
	_hits_done += 1


func _finish() -> void:
	_target = null
	fighter.end_action()
	if is_instance_valid(_visual):
		_visual.queue_free()


func _find_target() -> Node3D:
	var chest: Vector3 = fighter.global_position + Vector3.UP * 1.0
	var best: Node3D = null
	var best_distance: float = INF
	for target: Node3D in Melee.find_targets(fighter, chest, search_range, chest):
		if not target is CharacterBody3D:
			continue  # Fighters and dummies only, not terrain.
		var to_target: Vector3 = target.global_position - fighter.global_position
		to_target.y = 0.0
		if to_target.normalized().dot(fighter.aim_direction()) < 0.3:
			continue  # Must be in front of her.
		if to_target.length() < best_distance:
			best_distance = to_target.length()
			best = target
	return best


func _make_tornado(where: Vector3) -> Node3D:
	var root := Node3D.new()
	get_tree().current_scene.add_child(root)
	root.global_position = where
	for i in 6:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.6 + i * 0.15
		ring.outer_radius = 0.8 + i * 0.2
		var mesh := MeshInstance3D.new()
		mesh.mesh = ring
		mesh.material_override = Vfx.glow_material(Vfx.AIR, 0.3)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.position = Vector3(0.1 * (i % 2), 0.2 + i * 0.5, 0.0)
		root.add_child(mesh)
	return root
