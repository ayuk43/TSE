extends Move
## Hayate's Skill 2 (E): a small tornado appears ahead of her and pulls enemies
## into its centre for 2 s, dealing 12 damage in total.

@export var damage: float = 12.0         ## Total over the whole duration.
@export var duration: float = 2.0
@export var distance: float = 6.0        ## How far ahead it appears (stops at walls).
@export var radius: float = 3.5          ## Pull range.
@export var tick_interval: float = 0.5
@export var pull_speed: float = 6.0      ## m/s toward the centre.

var _time_left: float = 0.0
var _center: Vector3
var _since_tick: float = 0.0
var _visual: Node3D


func _perform() -> void:
	var aim: Vector3 = fighter.aim_direction()
	fighter.face(aim)
	fighter.start_action(0.3, &"cast", 0.5)
	var from: Vector3 = fighter.global_position + Vector3.UP * 1.0
	var result: Dictionary = fighter.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(from, from + aim * distance, Melee.WALL_MASK, [fighter.get_rid()]))
	var spot: Vector3 = from + aim * distance if result.is_empty() else (result.position as Vector3) - aim * 0.8
	_center = Vector3(spot.x, fighter.global_position.y if fighter.is_on_floor() else 0.0, spot.z)
	_time_left = duration
	_since_tick = 0.0
	_visual = _make_tornado()


func _physics_process(delta: float) -> void:
	if _time_left <= 0.0:
		return
	_time_left -= delta
	_since_tick += delta
	if is_instance_valid(_visual):
		_visual.rotate_y(delta * 9.0)
	var middle: Vector3 = _center + Vector3.UP * 1.0
	var tick: bool = _since_tick >= tick_interval - 0.001
	if tick:
		_since_tick -= tick_interval
	for target: Node3D in Melee.find_targets(fighter, middle, radius, middle):
		if not target is CharacterBody3D:
			continue
		var hit := Hit.new(scaled(damage * tick_interval / duration) if tick else 0.0, fighter)
		hit.is_damage_over_time = true  # No flinch; the pull does the moving.
		hit.effects.append(Pull.new(fighter, _center, pull_speed, 0.1))
		Hit.deliver(target, hit)
	if _time_left <= 0.0 and is_instance_valid(_visual):
		_visual.queue_free()


## A few spinning see-through rings stacked into a funnel.
func _make_tornado() -> Node3D:
	var root := Node3D.new()
	get_tree().current_scene.add_child(root)
	root.global_position = _center
	for i in 5:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.3 + i * 0.25
		ring.outer_radius = 0.5 + i * 0.3
		var mesh := MeshInstance3D.new()
		mesh.mesh = ring
		mesh.material_override = Vfx.glow_material(Vfx.AIR, 0.35)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.position = Vector3(0.12 * (i % 2), 0.3 + i * 0.6, 0.0)
		root.add_child(mesh)
	return root
