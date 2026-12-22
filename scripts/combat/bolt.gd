class_name Bolt
## Builds element-styled projectiles in code (fire blasts, ice spikes, stone
## chunks, air blasts, boulders...). They use Projectile, so shields block them
## and an Air Vortex can send them back.

enum Style { FIRE, WATER, ICE, ROCK, AIR, LIGHTNING, METAL, LAVA, SAND, THORN, SPIRIT, BLOOD, LIFE }

const COLORS: Dictionary = {
	Style.FIRE: Color(1.0, 0.45, 0.1), Style.WATER: Color(0.25, 0.6, 1.0), Style.ICE: Color(0.72, 0.9, 1.0),
	Style.ROCK: Color(0.55, 0.4, 0.26), Style.AIR: Color(0.95, 0.97, 1.0),
	Style.LIGHTNING: Color(0.65, 0.8, 1.0), Style.METAL: Color(0.7, 0.74, 0.8), Style.LAVA: Color(1.0, 0.38, 0.08),
	Style.SAND: Color(0.86, 0.74, 0.5), Style.THORN: Color(0.35, 0.6, 0.2), Style.SPIRIT: Color(0.72, 0.6, 1.0),
	Style.BLOOD: Color(0.75, 0.05, 0.1), Style.LIFE: Color(0.4, 1.0, 0.85),
}
## World (walls), Player, Targets, Shields, Terrain.
const MASK: int = 1 | 2 | 4 | 8 | 16


## Fires a projectile from `from` along `direction`. `size` is its radius (m).
## It flies `range_m` metres. explosion_radius > 0 = it explodes on impact.
static func fire(fighter: Node3D, from: Vector3, direction: Vector3, style: Style, size: float,
		speed: float, range_m: float, damage: float, push: float = 0.0, explosion_radius: float = 0.0) -> Projectile:
	var bolt := Projectile.new()
	bolt.collision_layer = 0
	bolt.collision_mask = MASK
	bolt.attacker = fighter
	bolt.direction = direction.normalized()
	bolt.speed = speed
	bolt.lifetime = range_m / maxf(speed, 0.1)
	bolt.damage = damage
	bolt.push = push
	bolt.explosion_radius = explosion_radius
	bolt.explosion_push = push
	bolt.impact_color = COLORS[style]
	var shape := SphereShape3D.new()
	shape.radius = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	bolt.add_child(collision)
	bolt.add_child(_body(style, size))
	if style not in [Style.ROCK, Style.FIRE, Style.METAL, Style.THORN, Style.SAND]:  # Fireballs bring their own light.
		var light := OmniLight3D.new()
		light.light_color = COLORS[style]
		light.light_energy = 2.0 if style != Style.AIR else 0.6
		light.omni_range = size * 8.0
		bolt.add_child(light)
	match style:
		Style.FIRE:
			Vfx.fireball(bolt, size)  # Real flames, smoke and embers, leaving a trail.
		Style.WATER:
			Vfx.trail(bolt, Vfx.WATER_LIGHT, size * 0.5, 30, 0.35, 4.0)
		Style.ICE:
			Vfx.trail(bolt, Vfx.ICE, size * 0.35, 20, 0.25)
		Style.ROCK:
			Vfx.trail(bolt, Vfx.DUST, size * 0.4, 16, 0.4, 1.0)
			bolt.spin_speed = 12.0
			bolt.explosion_debris = true
		Style.AIR:
			Vfx.trail(bolt, Color(0.92, 0.94, 1.0), size * 0.5, 30, 0.25)
		Style.LIGHTNING:
			Vfx.trail(bolt, Vfx.LIGHTNING, size * 0.6, 40, 0.18)
			bolt.add_child(Crackle.new())
		Style.METAL:
			Vfx.trail(bolt, Color(0.85, 0.88, 0.95), size * 0.25, 12, 0.12)
			bolt.spin_speed = 25.0
		Style.LAVA:
			Vfx.fireball(bolt, size * 0.7)
			Vfx.trail(bolt, Color(1.0, 0.35, 0.05), size * 0.5, 24, 0.4, -3.0)
		Style.SAND:
			Vfx.trail(bolt, Vfx.DUST, size * 0.9, 40, 0.5, 0.5)
		Style.THORN:
			Vfx.trail(bolt, Color(0.4, 0.7, 0.25), size * 0.3, 10, 0.15)
		Style.SPIRIT, Style.LIFE, Style.BLOOD:
			Vfx.trail(bolt, COLORS[style], size * 0.6, 30, 0.35)
	fighter.get_tree().current_scene.add_child(bolt)
	bolt.global_position = from
	if direction.length() > 0.01:
		bolt.look_at(from + direction, Vector3.UP if absf(direction.normalized().y) < 0.95 else Vector3.RIGHT)
	return bolt


## Where projectiles leave the fighter: chest height, a little in front.
static func muzzle(fighter: Player, forward: float = 0.7) -> Vector3:
	return fighter.global_position + Vector3.UP * 1.25 + fighter.aim_direction() * forward


## Glowing molten rock (lava bolts and pools).
static func lava_material() -> StandardMaterial3D:
	var lava := StandardMaterial3D.new()
	lava.albedo_color = Color(0.3, 0.05, 0.0)
	lava.emission_enabled = true
	lava.emission = Color(1.0, 0.35, 0.05)
	lava.emission_energy_multiplier = 2.6
	lava.emission_texture = VfxLook.tex("res://assets/textures/fire/fire_albedo.jpg")
	lava.uv1_scale = Vector3(2.0, 2.0, 1.0)
	lava.roughness = 0.4
	return lava


static func _body(style: Style, size: float) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	visual.name = "Mesh"
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	match style:
		Style.ICE:
			var cone := CylinderMesh.new()  # A spike pointing where it flies (-Z).
			cone.top_radius = 0.0
			cone.bottom_radius = size
			cone.height = size * 4.0
			cone.radial_segments = 6
			visual.mesh = cone
			visual.rotation.x = -PI / 2.0
			visual.material_override = Vfx.ice_material(0.8)
		Style.ROCK:
			# A rough chunk of broken stone, each one a different shape.
			visual.mesh = RockShapes.chunk()
			visual.material_override = VfxLook.rock_material()
			visual.scale = Vector3(randf_range(1.8, 2.4), randf_range(1.5, 2.1), randf_range(1.8, 2.6)) * size
			visual.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		Style.WATER:
			var ball := SphereMesh.new()
			ball.radius = size
			ball.height = size * 2.0
			visual.mesh = ball
			visual.material_override = VfxLook.water_material(0.85)
		Style.FIRE:
			pass  # Nothing solid: the fireball is all flames (see fire()).
		Style.METAL, Style.THORN:
			# A sharp shard / thorn pointing where it flies (-Z).
			var spike := CylinderMesh.new()
			spike.top_radius = 0.0
			spike.bottom_radius = size * (0.7 if style == Style.METAL else 0.5)
			spike.height = size * 5.0
			spike.radial_segments = 3 if style == Style.METAL else 5
			visual.mesh = spike
			visual.rotation.x = -PI / 2.0
			var surface := StandardMaterial3D.new()
			if style == Style.METAL:
				surface.albedo_color = Color(0.72, 0.74, 0.78)
				surface.metallic = 1.0
				surface.roughness = 0.25
			else:
				surface.albedo_color = Color(0.25, 0.4, 0.15)
				surface.roughness = 0.8
			visual.material_override = surface
		Style.LAVA:
			var blob := SphereMesh.new()
			blob.radius = size
			blob.height = size * 2.0
			visual.mesh = blob
			visual.material_override = lava_material()
		Style.SAND:
			pass  # Just a cloud of sand (the trail).
		_:
			var ball := SphereMesh.new()
			ball.radius = size
			ball.height = size * 2.0
			visual.mesh = ball
			var glow := StandardMaterial3D.new()
			glow.albedo_color = Color(COLORS[style], 0.85 if style != Style.AIR else 0.35)
			glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glow.emission_enabled = true
			glow.emission = COLORS[style]
			glow.emission_energy_multiplier = 3.0 if style == Style.FIRE else 1.2
			glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			visual.material_override = glow
			if style == Style.AIR:
				visual.scale = Vector3(1.0, 0.6, 1.8)  # A stretched gust.
	return visual
