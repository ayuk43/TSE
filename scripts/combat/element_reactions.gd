class_name ElementReactions
extends RefCounted
## Elemental reactions: when two DIFFERENT elements hit the same target within
## a short time (Balance.reaction_window, 2 s), something extra happens:
##   Water + Fire  = Steam Burst  explosion that blinds (the screen fogs)
##   Earth + Water = Mudlock      stuck in mud
##   Earth + Fire  = Magma        a lava pool that burns
##   Fire  + Air   = Firestorm    Burn spreads to everyone nearby
##   Earth + Air   = Sandstorm    no skills for a moment
##   Water + Air   = Tempest      a lightning strike that stuns
## Hit.deliver() calls on_element_hit() for every hit that lands. In a 1v1 match
## only one element hits each fighter, so reactions show up in team fights and
## in Practice (hit a dummy, press Tab to switch element, hit it again).
## All numbers are in data/balance.tres, group "Elemental reactions".

const E := CharacterLook.Element
const MARK: StringName = &"element_mark"
const BALANCE_PATH: String = "res://data/balance.tres"

## The two elements (smaller number first) -> reaction name.
const NAMES: Dictionary = {
	Vector2i(E.WATER, E.FIRE): "STEAM BURST",
	Vector2i(E.EARTH, E.WATER): "MUDLOCK",
	Vector2i(E.EARTH, E.FIRE): "MAGMA",
	Vector2i(E.FIRE, E.AIR): "FIRESTORM",
	Vector2i(E.EARTH, E.AIR): "SANDSTORM",
	Vector2i(E.WATER, E.AIR): "TEMPEST",
}
const COLORS: Dictionary = {
	"STEAM BURST": Color(0.92, 0.95, 1.0),
	"MUDLOCK": Color(0.62, 0.45, 0.28),
	"MAGMA": Color(1.0, 0.4, 0.1),
	"FIRESTORM": Color(1.0, 0.6, 0.2),
	"SANDSTORM": Color(0.9, 0.78, 0.5),
	"TEMPEST": Color(0.7, 0.8, 1.0),
}


## Called for every elemental hit that lands. Leaves an element mark on the
## target; a different element landing before the mark fades sets off a reaction.
static func on_element_hit(target: Node3D, hit: Hit) -> void:
	if target == null or not is_instance_valid(target):
		return
	var b: Balance = _balance(hit.attacker)
	var now: float = Time.get_ticks_msec() / 1000.0
	var mark: Dictionary = target.get_meta(MARK, {})
	if not mark.is_empty() and mark.element != hit.element and now - float(mark.time) <= b.reaction_window:
		target.remove_meta(MARK)  # Used up: the next reaction needs two new hits.
		var pair := Vector2i(mini(mark.element, hit.element), maxi(mark.element, hit.element))
		if NAMES.has(pair):
			react(NAMES[pair], target, hit.attacker, b)
		return
	target.set_meta(MARK, {"element": hit.element, "time": now})


## Sets off one reaction on `target`. `attacker` gets the credit.
static func react(reaction: String, target: Node3D, attacker: Node3D, b: Balance = null) -> void:
	if b == null:
		b = _balance(attacker)
	var spot: Vector3 = target.global_position
	var chest: Vector3 = spot + Vector3.UP * 1.0
	_popup(target, chest + Vector3.UP * 1.3, reaction)
	match reaction:
		"STEAM BURST":
			Vfx.burst(target, chest, b.steam_radius * 0.7, Color(0.95, 0.95, 0.95), 0.4)
			Vfx.smoke(target, chest, Color(0.95, 0.96, 1.0), 16, 2.6, 1.8, 2.0)
			Vfx.particles(target, chest, Color(0.95, 0.97, 1.0), 40, 6.0, 0.6, 1.0, 0.2)
			DamageZone.extinguish_in_sphere(target, spot, b.steam_radius)
			for victim: Node3D in _around(attacker, target, chest, b.steam_radius):
				_hit(victim, attacker, b.steam_damage, Melee.push_away(spot, victim, 4.0, 2.0), [Blind.new(attacker, b.steam_blind)])
		"MUDLOCK":
			Vfx.ground_circle(target, spot + Vector3.UP * 0.04, 1.4, Color(0.32, 0.22, 0.12), b.mud_root, 0.85)
			Vfx.sheet(target, spot + Vector3.UP * 0.4, Vfx.FLIPBOOKS + "splash_white.png", Vector2i(4, 4), 2.4, 0.5, Color(0.55, 0.4, 0.25), false)
			Vfx.debris(target, spot + Vector3.UP * 0.3, Vfx.EARTH, 10, 0.18, 1.2)
			_mud_legs(target, spot, b.mud_root)
			_hit(target, attacker, b.mud_damage, Vector3.ZERO, [Root.new(attacker, b.mud_root)])
		"MAGMA":
			_lava_pool(target, attacker, spot, b)
			Vfx.burst(target, spot + Vector3.UP * 0.5, 1.4, Vfx.FIRE, 0.35)
			Vfx.debris(target, spot + Vector3.UP * 0.3, Color(0.25, 0.1, 0.05), 10, 0.2, 2.0)
		"FIRESTORM":
			Vfx.swirl(target, spot, b.firestorm_radius * 0.6, Vfx.FIRE, 0.6, 1.2)
			for i in 12:
				var angle: float = TAU * i / 12.0
				var out := Vector3(sin(angle), 0.0, cos(angle))
				Vfx.particles(target, spot + out * 1.0 + Vector3.UP * 0.8, Vfx.FIRE, 8, 6.0, 0.5, -1.0, 0.16, out, 25.0)
			Vfx.flash(target, chest, Vfx.FIRE, 8.0, 10.0, 0.3)
			var stacks: int = b.firestorm_burn_stacks
			if target.get("status_effects"):
				stacks = maxi(stacks, (target.status_effects as StatusEffects).stacks(&"burn"))
			for victim: Node3D in _around(attacker, target, chest, b.firestorm_radius):
				var burn := Burn.new(attacker, 2.0, 3.0)
				burn.stacks = stacks
				_hit(victim, attacker, b.firestorm_damage, Vector3.ZERO, [burn])
		"SANDSTORM":
			Vfx.dust(target, spot, b.sand_radius, 70)
			Vfx.swirl(target, spot, b.sand_radius * 0.7, Vfx.DUST, 0.8, 1.6)
			Vfx.smoke(target, chest, Color(0.85, 0.72, 0.5), 14, 2.4, 1.0, 1.6)
			for victim: Node3D in _around(attacker, target, chest, b.sand_radius):
				_hit(victim, attacker, b.sand_damage, Vector3.ZERO, [Silence.new(attacker, b.sand_silence)])
		"TEMPEST":
			Vfx.lightning(target, spot, 14.0)
			Player.shake_near(target, spot, 0.15, 0.3, 10.0)
			_hit(target, attacker, b.tempest_damage, Vector3.ZERO, [Stun.new(attacker, b.tempest_stun)])


## The target plus anyone else near it (never the attacker).
static func _around(attacker: Node3D, target: Node3D, center: Vector3, radius: float) -> Array[Node3D]:
	var victims: Array[Node3D] = [target]
	for other: Node3D in Melee.find_targets(attacker as CollisionObject3D, center, radius, center):
		if other != target and other != attacker:
			victims.append(other)
	return victims


static func _hit(victim: Node3D, attacker: Node3D, damage: float, knockback: Vector3, effects: Array) -> void:
	if not is_instance_valid(victim):
		return
	var hit := Hit.new(damage, attacker if is_instance_valid(attacker) else null, knockback)
	hit.is_reaction = true
	hit.is_finisher = true  # Shown as a big number.
	for effect: StatusEffect in effects:
		hit.effects.append(effect)
	Hit.deliver(victim, hit)


## A glowing, crusted lava pool that burns whoever stands in it.
static func _lava_pool(target: Node3D, attacker: Node3D, spot: Vector3, b: Balance) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = b.magma_radius
	shape.height = 1.6
	var zone := DamageZone.create(target, shape, spot + Vector3.UP * 0.8, attacker)
	zone.damage_per_tick = b.magma_damage_per_tick
	zone.tick_interval = 0.5
	zone.lifetime = b.magma_time
	zone.burn_stacks_per_tick = 1
	zone.is_burning_ground = true
	zone.from_reaction = true
	zone.tag = &"lava"
	zone.add_to_group(&"lava")
	zone.set_meta(&"radius", b.magma_radius)
	var pool := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = b.magma_radius
	disc.bottom_radius = b.magma_radius
	disc.height = 0.06
	disc.radial_segments = 32
	pool.mesh = disc
	var lava := StandardMaterial3D.new()
	lava.albedo_color = Color(0.35, 0.06, 0.0)
	lava.emission_enabled = true
	lava.emission = Color(1.0, 0.35, 0.05)
	lava.emission_energy_multiplier = 2.6
	lava.emission_texture = VfxLook.tex("res://assets/textures/fire/fire_albedo.jpg")
	lava.uv1_scale = Vector3(2.0, 2.0, 1.0)
	lava.roughness = 0.4
	pool.material_override = lava
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.add_child(pool)
	pool.position = Vector3.DOWN * 0.76
	# Dark cooled crust rocks floating in it.
	for i in 6:
		var crust := RockShapes.rock(Vector3(randf_range(0.35, 0.7), 0.12, randf_range(0.35, 0.7)), VfxLook.rock_material(Color(0.25, 0.2, 0.18)))
		zone.add_child(crust)
		var angle: float = randf() * TAU
		crust.position = pool.position + Vector3(sin(angle), 0.03, cos(angle)) * randf_range(0.4, b.magma_radius - 0.3)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.45, 0.15)
	light.light_energy = 2.5
	light.omni_range = b.magma_radius * 2.5
	zone.add_child(light)
	for i in 3:
		var angle: float = TAU * i / 3.0 + randf()
		Vfx.flames(target, spot + Vector3(sin(angle), 0.0, cos(angle)) * b.magma_radius * 0.5, Vector3(0.5, 0.8, 0.5), b.magma_time)
	# Glow fades as it cools at the end.
	var fade := zone.create_tween()
	fade.tween_interval(maxf(b.magma_time - 0.8, 0.0))
	fade.tween_property(lava, "emission_energy_multiplier", 0.0, 0.8)
	fade.parallel().tween_property(light, "light_energy", 0.0, 0.8)


## Mud climbing up the legs for as long as the root lasts.
static func _mud_legs(target: Node3D, spot: Vector3, seconds: float) -> void:
	var mud := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.35
	cone.bottom_radius = 0.75
	cone.height = 0.7
	mud.mesh = cone
	mud.material_override = VfxLook.rock_material(Color(0.4, 0.28, 0.18), 0.3)
	target.get_tree().current_scene.add_child(mud)
	mud.global_position = spot + Vector3.DOWN * 0.4
	var tween := mud.create_tween()
	tween.tween_property(mud, "global_position:y", spot.y + 0.3, 0.15).set_ease(Tween.EASE_OUT)
	tween.tween_interval(maxf(seconds - 0.15, 0.1))
	tween.tween_property(mud, "global_position:y", spot.y - 0.5, 0.35).set_ease(Tween.EASE_IN)
	tween.tween_callback(mud.queue_free)


## Big floating reaction name above the target.
static func _popup(near: Node3D, at: Vector3, reaction: String) -> void:
	popup_text(near, at, reaction, COLORS.get(reaction, Color.WHITE))


## Shows a big word that pops up and floats away (reactions, PERFECT DODGE...).
static func popup_text(near: Node3D, at: Vector3, reaction: String, color: Color) -> void:
	var label := Label3D.new()
	label.text = reaction
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 96
	label.pixel_size = 0.005
	label.outline_size = 18
	label.modulate = color
	label.outline_modulate = Color(0.05, 0.05, 0.08)
	near.get_tree().current_scene.add_child(label)
	label.global_position = at
	label.scale = Vector3.ONE * 0.4
	var tween := label.create_tween()
	tween.tween_property(label, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.7)
	tween.tween_property(label, "global_position:y", at.y + 0.8, 0.5)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(label.queue_free)


static func _balance(attacker: Node3D) -> Balance:
	if is_instance_valid(attacker) and "balance" in attacker and attacker.balance is Balance:
		return attacker.balance
	return load(BALANCE_PATH) as Balance
