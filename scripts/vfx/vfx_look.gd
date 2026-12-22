class_name VfxLook
## The downloaded art used by the effects: sprite textures, flipbooks (sprite
## sheets that play like a film strip), photo textures, the FlameFX fire, the
## wind-trail shader and the rock model. Vfx uses these; abilities can too.
## Where each file came from (and its licence) is listed in CREDITS.md.

const SPRITES: String = "res://assets/vfx/sprites/"
const FLIPBOOKS: String = "res://assets/vfx/flipbooks/"
const FLAME_SCENE: String = "res://assets/vfx/BinbunVFX_Vol2/FlameFX/effects/fire/vfx_basic_fire_01.tscn"
const FIRE_OVERLAY: String = "res://assets/vfx/BinbunVFX_Vol2/FlameFX/effects/overlay/basic_fire_overlay_material.tres"
const WIND_TRAIL_SHADER: String = "res://assets/vfx/wind_trail/wind_trail_mesh.gdshader"
const ROCK_MESH: String = "res://assets/models/rock/Rock.obj"

static var _cache: Dictionary = {}


## Loads (once) and returns a resource.
static func res(path: String) -> Resource:
	if not _cache.has(path):
		_cache[path] = load(path)
	return _cache[path]


static func tex(path: String) -> Texture2D:
	return res(path) as Texture2D


# ---------------------------------------------------------------- particle sprites

## A camera-facing sprite material for particles. `frames` > 1x1 = a sprite
## sheet that plays once over each particle's life. `additive` = glows (fire,
## sparks, magic); otherwise it's see-through like smoke or water.
static func sprite_material(path: String, additive: bool, frames: Vector2i = Vector2i.ONE, soft: bool = true) -> StandardMaterial3D:
	var key: String = "spr|%s|%s|%s|%s" % [path, additive, frames, soft]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = tex(path)
	m.disable_receive_shadows = true
	if frames != Vector2i.ONE:
		m.particles_anim_h_frames = frames.x
		m.particles_anim_v_frames = frames.y
		m.particles_anim_loop = false
	if path.contains("particlefx_"):
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD  # These sheets have a black background.
	if soft:
		# Fades where it touches walls/floor instead of showing a hard cut line.
		m.proximity_fade_enabled = true
		m.proximity_fade_distance = 0.35
	_cache[key] = m
	return m


## Which sprite a colour of effect uses: [texture path, additive, frames].
## Fire -> flame licks, water -> droplets, ice -> sparkles, air -> wisps,
## dust/earth -> smoke, lightning -> electric sparks.
static func sprite_for(color: Color, trail: bool = false) -> Array:
	match _kind(color):
		&"fire":
			return [SPRITES + ("fire_01.png" if trail else "flame_05.png"), true, Vector2i.ONE]
		&"water":
			return [SPRITES + "circle_05.png", false, Vector2i.ONE]
		&"ice":
			return [SPRITES + ("star_06.png" if trail else "magic_05.png"), true, Vector2i.ONE]
		&"lightning":
			return [SPRITES + ("spark_03.png" if trail else "spark_01.png"), true, Vector2i.ONE]
		&"dust":
			return [SPRITES + "smoke_07.png", false, Vector2i.ONE]
		&"air":
			return [SPRITES + ("trace_01.png" if trail else "smoke_04.png"), true, Vector2i.ONE]
		_:
			return [SPRITES + "light_01.png" if not trail else SPRITES + "circle_05.png", true, Vector2i.ONE]


## Sorts an effect colour into an element family.
static func _kind(c: Color) -> StringName:
	if c.is_equal_approx(Vfx.LIGHTNING):
		return &"lightning"
	if c.is_equal_approx(Vfx.ICE):
		return &"ice"
	if c.is_equal_approx(Vfx.DUST) or c.is_equal_approx(Vfx.EARTH) or c.is_equal_approx(Vfx.EARTH_LIGHT):
		return &"dust"
	if c.s < 0.12 and c.v > 0.8:
		return &"air"
	var h: float = c.h
	if (h < 0.14 or h > 0.95) and c.s > 0.45:
		return &"fire" if c.v > 0.75 else &"dust"
	if h > 0.5 and h < 0.7:
		return &"ice" if c.s < 0.35 else &"water"
	return &"other"


static func kind(color: Color) -> StringName:
	return _kind(color)


# ---------------------------------------------------------------- surfaces

## Real sandstone (photo texture + bumps) for earth walls, pillars, slabs.
static func rock_material(tint: Color = Color(0.82, 0.74, 0.66), scale: float = 0.45) -> StandardMaterial3D:
	var key: String = "rock|%s|%s" % [tint, scale]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex("res://assets/textures/sandstone/sandstone_albedo.jpg")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = tex("res://assets/textures/sandstone/sandstone_normal.png")
	m.normal_scale = 1.2
	m.roughness = 0.95
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true  # Same grain size however big the rock is scaled.
	m.uv1_scale = Vector3.ONE * scale
	_cache[key] = m
	return m


## The textured rock model's own material (colour, bumps and roughness maps).
static func rock_model_material() -> StandardMaterial3D:
	if _cache.has(&"rock_model_mat"):
		return _cache[&"rock_model_mat"]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex("res://assets/models/rock/Rock_B.png")
	m.albedo_color = Color(1.25, 1.05, 0.85)  # Warmer, to match the arena's earth.
	m.normal_enabled = true
	m.normal_texture = tex("res://assets/models/rock/Rock_N.png")
	m.roughness_texture = tex("res://assets/models/rock/Rock_R.png")
	m.roughness = 1.0
	_cache[&"rock_model_mat"] = m
	return m


## A real rock you can scale (radius roughly 1 m at scale 1).
static func rock_mesh() -> Mesh:
	return res(ROCK_MESH) as Mesh


## Moving, see-through water with ripples, highlights and foam (shields,
## waves, whips, tentacles, water projectiles).
static func water_material(opacity: float = 0.75, tint: Color = Color(0.2, 0.55, 1.0), foam: float = 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = res("res://vfx/water_body.gdshader") as Shader
	m.set_shader_parameter("opacity", opacity)
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("foam_amount", foam)
	m.set_shader_parameter("normal_a", tex("res://assets/textures/water/Water_N_A.png"))
	m.set_shader_parameter("normal_b", tex("res://assets/textures/water/Water_N_B.png"))
	m.set_shader_parameter("uv_motion", tex("res://assets/textures/water/Water_UV.png"))
	m.set_shader_parameter("foam", tex("res://assets/textures/water/Foam.png"))
	m.set_shader_parameter("caustic", tex("res://assets/textures/water/Caustic.png"))
	m.set_shader_parameter("surface", tex("res://assets/textures/ocean/ocean_albedo.jpg"))
	return m


## Glowing, flowing fire (a real flame photo that scrolls and flickers).
static func fire_material(opacity: float = 0.9, energy: float = 2.5) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = res("res://vfx/fire_surface.gdshader") as Shader
	m.set_shader_parameter("flames", tex("res://assets/textures/fire/fire_albedo.jpg"))
	m.set_shader_parameter("opacity", opacity)
	m.set_shader_parameter("energy", energy)
	return m


## A looping, camera-facing sprite sheet on a quad (fireball cores etc.).
static func flipbook_material(path: String, frames: Vector2i, frame_count: int, fps: float, tint: Color = Color(1, 1, 1), energy: float = 1.5) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = res("res://vfx/flipbook.gdshader") as Shader
	m.set_shader_parameter("sheet", tex(path))
	m.set_shader_parameter("frames", Vector2(frames))
	m.set_shader_parameter("frame_count", frame_count)
	m.set_shader_parameter("fps", fps)
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("energy", energy)
	return m


## FlameFX's "on fire" layer you can lay over any mesh (material_overlay).
static func fire_overlay() -> Material:
	return res(FIRE_OVERLAY) as Material


## A fresh FlameFX fire (about 1 m tall at scale 1).
static func flame_scene() -> PackedScene:
	return res(FLAME_SCENE) as PackedScene


## The wind-trail ribbon material (shared shader, own colour).
static func wind_material(color: Color, loop_radius: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = res(WIND_TRAIL_SHADER) as Shader
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("fade_time", 2.0)
	m.set_shader_parameter("time_scale", 6.0)
	m.set_shader_parameter("wave_amplitude", 0.15)
	m.set_shader_parameter("wave_length", 5.0)  # Long streaks, not drops.
	m.set_shader_parameter("wave_count", 1.0)
	m.set_shader_parameter("twist_amplitude", 0.12)
	m.set_shader_parameter("loop_radius", loop_radius)
	m.set_shader_parameter("loop_count", 0.5)
	return m
