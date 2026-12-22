extends EnvoyMove
## Thorne Mirewood, the Swampwalker (Water branch: plant control). A swamp
## guardian who draws water from plants to grow vines, roots and armour.
## Techniques: root_crush, thorn_volley, strangling_roots, bark_armor,
## root_tunnel, swamp_colossus, overgrowth (passive).

const VINE := Color(0.3, 0.55, 0.18)

var _armor_left: float = 0.0
var _armor_fx: Node3D = null
var _giant_left: float = 0.0
var _patches: Array[Dictionary] = []  # {spot, left, ring}
var _heal_tick: float = 0.0


static func wood_material() -> StandardMaterial3D:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.3, 0.22, 0.12)
	wood.roughness = 0.95
	wood.albedo_texture = VfxLook.tex("res://assets/textures/sandstone/sandstone_albedo.jpg") if ResourceLoader.exists("res://assets/textures/sandstone/sandstone_albedo.jpg") else null
	wood.uv1_triplanar = true
	wood.uv1_scale = Vector3(1.5, 4.0, 1.5)
	return wood


## Thick roots bursting out of the ground around `spot`, then sinking back.
func roots(spot: Vector3, count: int, height: float, stay: float, spread: float = 0.9) -> void:
	var wood := wood_material()
	for i in count:
		var root := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.03
		cone.bottom_radius = randf_range(0.12, 0.22) * height
		cone.height = height * randf_range(0.8, 1.2)
		cone.radial_segments = 7
		root.mesh = cone
		root.material_override = wood
		get_tree().current_scene.add_child(root)
		var angle: float = TAU * i / count + randf_range(-0.3, 0.3)
		var out := Vector3(sin(angle), 0.0, cos(angle))
		var base: Vector3 = spot + out * spread * randf_range(0.6, 1.0)
		root.global_position = base + Vector3.DOWN * cone.height
		# Lean the root in over the middle, like grabbing fingers.
		root.rotate(out.cross(Vector3.UP).normalized(), -randf_range(0.25, 0.6))
		var tween := root.create_tween()
		tween.tween_property(root, "global_position:y", spot.y + cone.height * 0.4, 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tween.tween_interval(stay)
		tween.tween_property(root, "global_position:y", spot.y - cone.height * 0.6, 0.5).set_ease(Tween.EASE_IN)
		tween.tween_callback(root.queue_free)
	Vfx.debris(fighter, spot + Vector3.UP * 0.3, Vfx.EARTH, 8, 0.15, 1.2)
	Vfx.dust(fighter, spot, 1.2, 12)
	_leave_patch(spot)


## Passive Overgrowth: skills leave vine patches; the passive node keeps them.
func _leave_patch(spot: Vector3) -> void:
	var passive: Move = fighter.get_move(Slot.PASSIVE)
	if passive is EnvoyMove and (passive as EnvoyMove).technique == &"overgrowth":
		passive.call(&"add_patch", spot)


func add_patch(spot: Vector3) -> void:
	var seconds: float = duration
	var mark := ring(spot, 1.3, VINE, seconds, 0.55)
	_patches.append({"spot": spot, "left": seconds, "ring": mark})
	for i in 5:
		var leaf := MeshInstance3D.new()
		var blade := PrismMesh.new()
		blade.size = Vector3(0.12, randf_range(0.25, 0.5), 0.05)
		leaf.mesh = blade
		var green := StandardMaterial3D.new()
		green.albedo_color = Color(0.25, 0.5, 0.15)
		leaf.material_override = green
		get_tree().current_scene.add_child(leaf)
		leaf.global_position = spot + Vector3(randf_range(-1, 1), 0.12, randf_range(-1, 1))
		leaf.rotation.y = randf() * TAU
		free_later(leaf, seconds)


## F  Root Crush: thick roots burst from the floor under the enemy.
func t_root_crush() -> void:
	aim()
	cast(0.45, 0.2)
	var spot: Vector3 = spot_ahead(reach, 30.0)
	Vfx.dust(fighter, spot, 1.0, 8)
	if not await wait(0.25):
		return
	roots(spot, 6, 1.8, 0.5, 0.7)
	strike_area(spot + Vector3.UP * 0.8, 1.5, damage, 2.0, 6.0, Callable(), true)


## E  Thorn Volley: three thorns; each hit poisons (Amount damage per second
## for Duration s).
func t_thorn_volley() -> void:
	var direction: Vector3 = aim()
	cast(0.3, 0.6)
	for i in 3:
		var turned: Vector3 = direction.rotated(Vector3.UP, deg_to_rad((i - 1) * 7.0))
		shoot(Bolt.Style.THORN, 0.12, 34.0, reach, damage, 1.0, 0.0,
				func() -> Array: return [Poison.new(fighter, amount, duration)], turned)


## C  Strangling Roots: roots grab the enemy's legs for Duration s.
func t_strangling_roots() -> void:
	aim()
	cast(0.4, 0.3)
	var target: Node3D = target_ahead(reach, 30.0)
	var spot: Vector3 = ground_below(target.global_position) if target else spot_ahead(reach)
	roots(spot, 5, 1.1, duration, 0.45)
	if target:
		strike(target, damage, Vector3.ZERO, [Root.new(fighter, duration)])


## Q  Bark Armor: bark grows over you: Amount less damage (0.25 = 25%) for
## Duration s.
func t_bark_armor() -> void:
	cast(0.4, 0.3)
	_armor_left = duration
	if is_instance_valid(_armor_fx):
		_armor_fx.queue_free()
	_armor_fx = Node3D.new()
	fighter.add_child(_armor_fx)
	var wood := wood_material()
	for i in 9:
		var plate := RockShapes.rock(Vector3(0.35, randf_range(0.3, 0.5), 0.14), wood)
		_armor_fx.add_child(plate)
		var angle: float = TAU * i / 9.0
		plate.position = Vector3(sin(angle) * 0.32, 0.6 + (i % 3) * 0.4, cos(angle) * 0.25)
		plate.rotation.y = angle
	_armor_fx.scale = Vector3.ONE * 0.1
	_armor_fx.create_tween().tween_property(_armor_fx, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	_leave_patch(ground_below(fighter.global_position))


func damage_taken_multiplier() -> float:
	if technique == &"bark_armor" and _armor_left > 0.0:
		return 1.0 - amount
	return 1.0


## Shift  Root Tunnel: sink into the vines and come out up to Reach m away.
func t_root_tunnel() -> void:
	var direction: Vector3 = fighter.input_direction()
	if direction == Vector3.ZERO:
		direction = fighter.aim_direction()
	fighter.start_action(0.45, &"cast", 0.0, true)
	fighter.velocity = Vector3.ZERO
	roots(ground_below(fighter.global_position), 4, 0.9, 0.1, 0.5)
	fighter.set_body_visible(false)
	if not await wait(0.3):
		fighter.set_body_visible(true)
		return
	var spot: Vector3 = blink(reach, direction)
	fighter.set_body_visible(true)
	roots(ground_below(spot), 5, 1.1, 0.2, 0.6)
	fighter.end_action()


## R  Swamp Colossus: become a giant vine creature for Duration s: longer reach
## and heavier hits (combo x1.5). Slams the ground for Damage when it starts.
func t_swamp_colossus() -> void:
	cast(0.6, 0.0)
	_giant_left = duration
	fighter.set_meta(&"colossus", true)
	var grow := fighter.create_tween()
	grow.tween_method(func(k: float) -> void: fighter.set_model_size(k), 1.0, amount, 0.5).set_trans(Tween.TRANS_BACK)
	var center: Vector3 = ground_below(fighter.global_position)
	roots(center, 10, 2.2, 0.6, 2.2)
	Player.shake_near(fighter, center, 0.2, 0.35, 16.0)
	strike_area(center + Vector3.UP, reach, damage, 9.0, 5.0, Callable(), true)
	free_later(Vfx.trail(fighter, VINE, 0.3, 30, 0.6, 1.0), duration)


func _tick(delta: float) -> void:
	match technique:
		&"bark_armor":
			if _armor_left > 0.0:
				_armor_left -= delta
				if _armor_left <= 0.0 and is_instance_valid(_armor_fx):
					fade_out(_armor_fx, 0.3)
		&"swamp_colossus":
			if _giant_left > 0.0:
				_giant_left -= delta
				if _giant_left <= 0.0 or fighter.is_knocked_out:
					_giant_left = 0.0
					fighter.remove_meta(&"colossus")
					fighter.set_model_size(1.0)
		&"overgrowth":
			_run_patches(delta)


## Standing on a vine patch heals Amount of your health per second (0.02 = 2%).
func _run_patches(delta: float) -> void:
	var standing: bool = false
	for patch: Dictionary in _patches.duplicate():
		patch.left -= delta
		if patch.left <= 0.0:
			_patches.erase(patch)
			continue
		if fighter.global_position.distance_to(patch.spot) <= 1.4:
			standing = true
	if standing and fighter.health.current < fighter.health.max_health and not fighter.is_knocked_out:
		_heal_tick += delta
		if _heal_tick >= 1.0:
			_heal_tick -= 1.0
			fighter.heal(fighter.health.max_health * amount)
	else:
		_heal_tick = 0.0


func t_overgrowth() -> void:
	pass
