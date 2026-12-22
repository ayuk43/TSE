extends Move
## Homura's Skill 3 (R): a ring of fire around her for 3 s. It blocks enemy
## projectiles and burns enemies touching it for 6 damage per hit (each target
## at most once every 0.5 s). The ring moves with her.

@export var duration: float = 3.0
@export var radius: float = 2.5
@export var damage_per_hit: float = 6.0
@export var hit_interval: float = 0.5

var _ring: DamageZone


func _perform() -> void:
	fighter.start_action(0.3, &"guard", 0.5)
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 2.6
	_ring = DamageZone.create(fighter, shape, Vector3.UP * 1.3, fighter, fighter)
	_ring.damage_per_tick = scaled(damage_per_hit)
	_ring.tick_interval = hit_interval
	_ring.lifetime = duration
	_ring.blocks_projectiles = true
	_ring.melt_radius = radius
	_add_visual(_ring)


func is_active() -> bool:
	return is_instance_valid(_ring)


func hud_status() -> String:
	return "Active" if is_active() else super()


## A flickering wall of fire (an open tube) plus a bright ring on the floor.
func _add_visual(ring: DamageZone) -> void:
	var wall := CylinderMesh.new()
	wall.top_radius = radius
	wall.bottom_radius = radius
	wall.height = 1.6
	wall.cap_top = false
	wall.cap_bottom = false
	var wall_mesh := MeshInstance3D.new()
	wall_mesh.mesh = wall
	wall_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := Vfx.glow_material(Vfx.FIRE, 0.35)
	wall_mesh.material_override = material
	wall_mesh.position = Vector3.UP * -0.5  # The ring area sits 1.3 m up; the wall starts at the floor.
	ring.add_child(wall_mesh)

	var edge := TorusMesh.new()
	edge.inner_radius = radius - 0.12
	edge.outer_radius = radius + 0.12
	var edge_mesh := MeshInstance3D.new()
	edge_mesh.mesh = edge
	edge_mesh.material_override = Vfx.glow_material(Vfx.FIRE_LIGHT, 0.9)
	edge_mesh.position = Vector3.UP * -1.25
	ring.add_child(edge_mesh)

	var light := OmniLight3D.new()
	light.light_color = Vfx.FIRE
	light.light_energy = 2.0
	light.omni_range = radius * 2.0
	ring.add_child(light)

	var flicker := wall_mesh.create_tween().set_loops()
	flicker.tween_property(material, "albedo_color:a", 0.5, 0.12)
	flicker.tween_property(material, "albedo_color:a", 0.25, 0.15)
