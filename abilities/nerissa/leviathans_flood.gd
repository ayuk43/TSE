extends Move
## Nerissa's ultimate (F, costs 100 energy): a wave rushes across the arena. It
## hits everyone in its path once (55 damage, a big push, Soaked) and puts out
## fire. Where it stops (at a room wall, or after max_distance) it freezes into
## an ice wall that lasts 8 s and can be broken (fire melts it fast).

@export var damage: float = 55.0
@export var speed: float = 14.0         ## m/s
@export var max_distance: float = 40.0  ## Far enough to cross the arena.
@export var wave_width: float = 7.0
@export var wave_height: float = 2.2
@export var push: float = 9.0
@export var lift: float = 2.0
@export var soaked_duration: float = 3.0
@export_group("Ice wall")
@export var wall_thickness: float = 0.9
@export var wall_health: float = 120.0
@export var wall_lifetime: float = 8.0

var _active: bool = false
var _origin: Vector3
var _direction: Vector3
var _travelled: float = 0.0
var _stop_at: float = 0.0
var _wave: MeshInstance3D
var _already_hit: Array[Node3D] = []


func _perform() -> void:
	var aim: Vector3 = fighter.aim_direction()
	fighter.face(aim)
	fighter.start_action(0.5, &"slam", 0.0)
	_origin = fighter.global_position
	_direction = aim
	_travelled = 1.0
	_already_hit.clear()
	# The wave rolls over cover; only the room walls stop it (checked 3 m up).
	var from: Vector3 = _origin + Vector3.UP * 3.0
	var result: Dictionary = fighter.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(from, from + aim * max_distance, Melee.WALL_MASK, [fighter.get_rid()]))
	_stop_at = max_distance if result.is_empty() else from.distance_to(result.position) - wall_thickness
	var mesh := BoxMesh.new()
	mesh.size = Vector3(wave_width, wave_height, 1.2)
	_wave = MeshInstance3D.new()
	_wave.mesh = mesh
	_wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wave.material_override = Vfx.glow_material(Vfx.WATER, 0.55)
	get_tree().current_scene.add_child(_wave)
	_wave.rotation.y = atan2(aim.x, aim.z)
	_place_wave()
	_active = true


func _place_wave() -> void:
	_wave.global_position = _origin + _direction * _travelled + Vector3.UP * wave_height * 0.5


func _physics_process(delta: float) -> void:
	if not _active:
		return
	_travelled = minf(_travelled + speed * delta, _stop_at)
	_place_wave()
	var front: Vector3 = _origin + _direction * _travelled
	DamageZone.extinguish_in_sphere(fighter, front, wave_width * 0.5)
	# Everyone the wave front touches (a box as wide as the wave).
	var box := BoxShape3D.new()
	box.size = Vector3(wave_width, wave_height, 1.6)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = _wave.global_transform
	query.collision_mask = 2 | 4  # Fighters and dummies (not terrain).
	query.exclude = [fighter.get_rid()]
	for result: Dictionary in fighter.get_world_3d().direct_space_state.intersect_shape(query, 16):
		var target: Node3D = result.collider as Node3D
		if target == null or target in _already_hit or not target.has_method("receive_hit"):
			continue
		_already_hit.append(target)
		var hit := Hit.new(scaled(damage), fighter, _direction * push + Vector3.UP * lift)
		hit.is_finisher = true
		hit.effects.append(Soaked.new(fighter, soaked_duration))
		Hit.deliver(target, hit)
	if _travelled >= _stop_at:
		_active = false
		_wave.queue_free()
		Vfx.debris(fighter, front + Vector3.UP * 1.0, Vfx.ICE, 12, 0.3, 2.0)
		TerrainPiece.create_box(fighter, front, _direction, Vector3(wave_width, wave_height, wall_thickness),
			TerrainPiece.Substance.ICE, wall_health, wall_lifetime)
