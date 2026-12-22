class_name TerrainPiece
extends StaticBody3D
## Something a fighter created in the arena (an ice wall now; earth slabs later).
## It is solid: it blocks movement, attacks and projectiles like a wall. It has
## health, so attacks can break it, and it disappears after `lifetime` seconds.
## Fire does extra damage to ice (it melts fast).

enum Substance { ICE, EARTH }

const TERRAIN_LAYER: int = 16  ## Physics layer 5 "Terrain" (attacks can hit it).

var substance: Substance = Substance.ICE
var health: float = 100.0
var lifetime: float = 8.0
## Damage multiplier for fire hitting ice.
var fire_vs_ice: float = 5.0  ## One Fireball (24 x 5 = 120) melts a full ice wall.

var _age: float = 0.0
var _color: Color


## Creates a box-shaped piece standing on the floor at `base` (bottom centre),
## facing `facing`.
static func create_box(near: Node, base: Vector3, facing: Vector3, size: Vector3, p_substance: Substance,
		p_health: float = 100.0, p_lifetime: float = 8.0) -> TerrainPiece:
	var piece := TerrainPiece.new()
	piece.substance = p_substance
	piece.health = p_health
	piece.lifetime = p_lifetime
	piece._color = Vfx.ICE if p_substance == Substance.ICE else Vfx.EARTH_LIGHT
	piece.collision_layer = Melee.WALL_MASK | TERRAIN_LAYER  # Solid like a wall, and hittable.
	piece.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3.UP * size.y * 0.5
	piece.add_child(collision)
	var visual := Node3D.new()  # Everything you see; grows out of the floor.
	visual.position = Vector3.UP * size.y * 0.5
	piece.add_child(visual)
	if p_substance == Substance.ICE:
		var mesh := BoxMesh.new()
		mesh.size = size
		var block := MeshInstance3D.new()
		block.mesh = mesh
		block.material_override = Vfx.glow_material(Vfx.ICE, 0.7)
		visual.add_child(block)
	else:
		_rough_stone(visual, size)
	near.get_tree().current_scene.add_child(piece)
	piece.global_position = base
	piece.rotation.y = atan2(facing.x, facing.z)
	# Grow out of the floor (the collision is solid straight away).
	visual.scale = Vector3(1.0, 0.05, 1.0)
	visual.position.y = 0.0
	var grow := piece.create_tween().set_parallel(true)
	grow.tween_property(visual, "scale", Vector3.ONE, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	grow.tween_property(visual, "position:y", size.y * 0.5, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	return piece


## Broken, uneven stone instead of a neat box: a few rough rocks jammed
## together, filling about `size` (centred on `holder`).
static func _rough_stone(holder: Node3D, size: Vector3) -> void:
	var count: int = clampi(roundi(size.x / 1.3), 1, 5)  # Wide walls = several big rocks side by side.
	var step: float = size.x / count
	for i in count:
		var rock := RockShapes.rock(Vector3(step * randf_range(1.45, 1.7), size.y * randf_range(1.0, 1.15), size.z * randf_range(1.3, 1.6)))
		rock.rotation.y = randf_range(-0.15, 0.15)  # Stay roughly in line.
		rock.position = Vector3(-size.x * 0.5 + step * (i + 0.5), randf_range(-0.1, 0.08) * size.y, randf_range(-0.08, 0.08))
		holder.add_child(rock)
	# Loose rocks wedged along the top for a jagged edge.
	for i in count + 1:
		var s: float = randf_range(0.35, 0.6)
		var cap := RockShapes.rock(Vector3(s * 1.3, s, s * 1.1))
		cap.position = Vector3(randf_range(-0.5, 0.5) * size.x, size.y * 0.45, randf_range(-0.15, 0.15))
		holder.add_child(cap)


## Attacks damage it. Returns 0 so hitting terrain never gives ultimate energy.
func receive_hit(hit: Hit) -> float:
	var amount: float = hit.damage
	if substance == Substance.ICE and hit.element == CharacterLook.Element.FIRE:
		amount *= fire_vs_ice  # Fire melts ice fast.
	health -= amount
	DamageNumber.spawn(self, global_position + Vector3.UP * 1.5, amount, _color)
	if health <= 0.0:
		shatter()
	return 0.0


func shatter() -> void:
	if is_queued_for_deletion():
		return
	Vfx.debris(self, global_position + Vector3.UP * 1.0, _color, 14, 0.35, 2.5)
	queue_free()


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		shatter()
