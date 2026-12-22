extends RideMove
## Ice Slide (hold Shift): ride a track of ice that freezes under your feet and
## climbs into the air as you go, held up by icicle legs. Steer with WASD; let
## go of Shift to stop. The track stays for a few seconds (you can run on it),
## then melts.

var _frost: CPUParticles3D = null
var _legs_since: float = 0.0


func _cooldown_seconds() -> float:
	return (nums() as WaterBalance).slide_cooldown


func _ride_numbers() -> Dictionary:
	var b: WaterBalance = nums()
	return {speed = b.slide_speed, max_time = b.slide_max_time, rise_speed = b.slide_rise_speed,
			max_height = b.slide_max_height, track_life = b.slide_track_life}


func _on_ride_start() -> void:
	_legs_since = 0.0
	Vfx.particles(fighter, fighter.global_position + Vector3.UP * 0.2, Vfx.ICE, 24, 3.0, 0.4, 3.0, 0.07)
	_frost = Vfx.trail(fighter, Vfx.ICE, 0.07, 40, 0.5, 2.0)  # Ice dust kicked up behind.
	_frost.position = Vector3.UP * 0.1


func _while_riding(_delta: float) -> void:
	if randf() < 0.5:
		Vfx.particles(fighter, fighter.global_position + Vector3.UP * 0.1, Vfx.ICE, 2, 2.0, 0.3, 2.0, 0.05, -_heading + Vector3.UP * 0.3, 40.0)


func _on_ride_end() -> void:
	if is_instance_valid(_frost):
		_frost.emitting = false
		_frost.get_tree().create_timer(0.6, false).timeout.connect(_frost.queue_free)
	_frost = null


func _build_segment(a: Vector3, b: Vector3, ground: float) -> Node3D:
	var look := MeshInstance3D.new()
	var ice := Vfx.ice_material(0.75)
	look.material_override = ice
	look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var piece := _slab(a, b, 1.1, 0.22, look)
	piece.set_meta(&"ice", ice)
	# Freezes into place: grows from thin to full.
	look.scale = Vector3(0.3, 0.3, 1.0)
	look.create_tween().tween_property(look, "scale", Vector3.ONE, 0.12)
	# An icicle leg down to the ground every few pieces, once the track is up.
	_legs_since += a.distance_to(b)
	var height: float = b.y - ground
	if height > 0.4 and _legs_since >= 2.0:
		_legs_since = 0.0
		var leg := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.16
		cone.bottom_radius = 0.04  # Thin where it meets the floor, like an icicle.
		cone.height = height
		cone.radial_segments = 7
		leg.mesh = cone
		leg.material_override = ice
		leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fighter.get_tree().current_scene.add_child(leg)
		leg.global_position = Vector3(b.x, ground + height * 0.5, b.z)
		leg.reparent(piece, true)  # Melts with its piece.
	Vfx.particles(fighter, b, Vfx.ICE, 4, 1.5, 0.4, 1.0, 0.06)
	return piece


func _take_down(piece: Node3D) -> void:
	var ice: ShaderMaterial = piece.get_meta(&"ice")
	(piece as CollisionObject3D).collision_layer = 0  # Melting: you fall through.
	var tween := piece.create_tween()
	tween.tween_method(func(v: float) -> void: ice.set_shader_parameter("opacity", v), 0.75, 0.0, 0.6)
	tween.tween_callback(piece.queue_free)
