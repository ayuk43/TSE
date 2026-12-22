extends EnvoyMove
## Lumi Spiritveil, the Wanderer (Air branch: spirit projection). A quiet mystic
## who sends her spirit out of her body to fight in two places at once.
## Techniques: soul_push, spirit_wisp, projection, astral_swap, phase_step,
## spirit_realm_rift, spirit_sight (passive).

const SPIRIT := Color(0.72, 0.6, 1.0)
const COPY_META: StringName = &"spirit_copy"

# Projection
var _copy: Node3D = null
var _copy_left: float = 0.0
var _copy_swing: float = 0.0
# Spirit Realm Rift
var _rift_target: Node3D = null
var _rift_left: float = 0.0
var _rift_bubble: Node3D = null
# Spirit Sight
var _sight_wait: float = 0.0
var _sight_markers: Dictionary = {}  # target -> Label3D


## F  Soul Push: a wave of spirit energy that knocks back and cancels the
## enemy's attack.
func t_soul_push() -> void:
	var direction: Vector3 = aim()
	cast(0.4, 0.2)
	if not await wait(0.15):
		return
	var center: Vector3 = chest_of(fighter) + direction * 1.5
	Vfx.burst(fighter, center, 1.4, SPIRIT, 0.3)
	Vfx.swirl(fighter, fighter.global_position + direction * 1.5, 1.6, SPIRIT, 0.35, 1.2)
	Vfx.particles(fighter, center, SPIRIT, 24, 6.0, 0.4, 0.0, 0.1, direction, 40.0)
	for target: Node3D in strike_cone(reach, 50.0, damage, 12.0, 2.5):
		interrupt(target)


## E  Spirit Wisp: a homing orb of light. It seeks a marked enemy first.
func t_spirit_wisp() -> void:
	aim()
	cast(0.25, 0.7)
	var target: Node3D = _marked_enemy(reach)
	if target == null:
		target = target_ahead(reach, 45.0)
	var wisp := shoot(Bolt.Style.SPIRIT, 0.18, 14.0, reach * 1.4, damage, 2.0)
	wisp.homing_target = target
	wisp.homing_turn = 5.0


func _marked_enemy(max_range: float) -> Node3D:
	var center: Vector3 = chest_of(fighter)
	for target: Node3D in Melee.find_targets(fighter, center, max_range, center, true):
		if target.get("status_effects") and (target.status_effects as StatusEffects).has(&"spirit_mark"):
			return target
	return null


## C  Projection: a spirit copy of you goes forward for Duration s and fights
## on its own (Damage per hit). Meanwhile your real body takes Amount x damage.
func t_projection() -> void:
	var direction: Vector3 = aim()
	cast(0.3, 0.3)
	_remove_copy()
	_copy = _make_copy()
	get_tree().current_scene.add_child(_copy)
	_copy.global_position = clear_point(fighter.global_position + Vector3.UP * 0.1, direction, 2.5)
	_copy_left = duration
	_copy_swing = 0.6
	fighter.set_meta(COPY_META, _copy)
	Vfx.burst(fighter, chest_of(fighter), 0.8, SPIRIT, 0.3)


## A glowing, see-through spirit body.
func _make_copy() -> Node3D:
	var copy := Node3D.new()
	copy.name = "SpiritCopy"
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color = Color(SPIRIT, 0.45)
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.3
	capsule.height = 1.4
	body.mesh = capsule
	body.material_override = material
	body.position = Vector3.UP * 0.95
	copy.add_child(body)
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.2
	sphere.height = 0.4
	head.mesh = sphere
	head.material_override = material
	head.position = Vector3.UP * 1.85
	copy.add_child(head)
	var light := OmniLight3D.new()
	light.light_color = SPIRIT
	light.light_energy = 1.5
	light.omni_range = 4.0
	light.position = Vector3.UP * 1.2
	copy.add_child(light)
	var trail := Vfx.trail(copy, SPIRIT, 0.15, 30, 0.5, 1.0)
	trail.position = Vector3.UP * 1.0
	var bob := body.create_tween().set_loops()
	bob.tween_property(copy, "scale", Vector3(1.04, 0.97, 1.04), 0.5)
	bob.tween_property(copy, "scale", Vector3.ONE, 0.5)
	return copy


func _remove_copy() -> void:
	if is_instance_valid(_copy):
		Vfx.burst(_copy, _copy.global_position + Vector3.UP, 0.7, SPIRIT, 0.3)
		_copy.queue_free()
	_copy = null
	_copy_left = 0.0
	if fighter and fighter.has_meta(COPY_META):
		fighter.remove_meta(COPY_META)


## The copy floats to the nearest enemy and strikes it.
func _run_copy(delta: float) -> void:
	_copy_left -= delta
	if _copy_left <= 0.0 or not is_instance_valid(_copy) or fighter.is_knocked_out:
		_remove_copy()
		return
	var center: Vector3 = _copy.global_position + Vector3.UP
	var best: Node3D = null
	var best_distance: float = 16.0
	for target: Node3D in Melee.find_targets(fighter, center, 16.0, center, true):
		var d: float = target.global_position.distance_to(_copy.global_position)
		if d < best_distance:
			best_distance = d
			best = target
	if best == null:
		return
	var to: Vector3 = best.global_position - _copy.global_position
	to.y = 0.0
	if to.length() > 1.2:
		_copy.global_position += to.normalized() * minf(7.0 * delta, to.length() - 1.2)
		_copy.global_position.y = lerpf(_copy.global_position.y, best.global_position.y, 0.2)
	_copy.look_at(_copy.global_position + to.normalized() * Vector3(1, 0, 1) + Vector3(0.001, 0, 0), Vector3.UP)
	_copy_swing -= delta
	if _copy_swing <= 0.0 and to.length() <= 1.8:
		_copy_swing = 0.75
		var palm: Vector3 = _copy.global_position + Vector3.UP * 1.2 + to.normalized() * 0.8
		Vfx.burst(_copy, palm, 0.5, SPIRIT, 0.2)
		strike(best, damage, to.normalized() * 2.0)


## Q  Astral Swap: swap places with your spirit copy (needs a copy out).
func t_astral_swap() -> void:
	var copy: Node3D = fighter.get_meta(COPY_META, null)
	if not is_instance_valid(copy):
		return
	var mine: Vector3 = fighter.global_position
	var theirs: Vector3 = copy.global_position
	Vfx.zap(fighter, mine + Vector3.UP, theirs + Vector3.UP, SPIRIT, 0.05, 0.25, 2)
	Vfx.burst(fighter, mine + Vector3.UP, 0.8, SPIRIT, 0.3)
	Vfx.burst(fighter, theirs + Vector3.UP, 0.8, SPIRIT, 0.3)
	fighter.global_position = theirs
	fighter.velocity = Vector3.ZERO
	copy.global_position = mine


func can_use() -> bool:
	if technique == &"astral_swap" and fighter and not is_instance_valid(fighter.get_meta(COPY_META, null)):
		return false  # No copy to swap with.
	return super()


## Shift  Phase Step: a dash (Reach m) that passes through enemies.
func t_phase_step() -> void:
	var direction: Vector3 = dash(reach, 0.25, Vector3.ZERO, Callable(), true)
	Vfx.particles(fighter, chest_of(fighter), SPIRIT, 20, 2.0, 0.5, 0.5, 0.1, -direction, 40.0)
	fighter.set_body_visible(false)
	await wait(0.22)
	if fighter:
		fighter.set_body_visible(true)


## R  Spirit Realm Rift: pulls the enemy into a spirit bubble for Duration s:
## no skills, and you deal Amount more damage to them (0.3 = +30%).
func t_spirit_realm_rift() -> void:
	aim()
	cast(0.5, 0.2)
	var target: Node3D = target_ahead(reach, 40.0)
	if target == null:
		Vfx.burst(fighter, spot_ahead(reach) + Vector3.UP, 1.5, SPIRIT, 0.4)
		return
	_rift_target = target
	_rift_left = duration
	strike(target, damage * 0.5, Vector3.ZERO, [Silence.new(fighter, duration)], true)
	_rift_bubble = Node3D.new()
	target.add_child(_rift_bubble)
	_rift_bubble.position = Vector3.UP * 1.0
	var shell := glow_ball(_rift_bubble, SPIRIT, 1.6, 2.0)
	(shell.material_override as StandardMaterial3D).albedo_color = Color(SPIRIT, 0.18)
	Vfx.swirl(fighter, target.global_position, 2.0, SPIRIT, 0.6, 1.5)


func _end_rift() -> void:
	if is_instance_valid(_rift_target):
		Vfx.burst(fighter, chest_of(_rift_target), 1.8, SPIRIT, 0.4)
		strike(_rift_target, damage * 0.5, Vector3.UP * 3.0, [], true)
	if is_instance_valid(_rift_bubble):
		_rift_bubble.queue_free()
	_rift_target = null


func damage_against(target: Node, _hit: Hit) -> float:
	if technique == &"spirit_realm_rift" and _rift_left > 0.0 and target == _rift_target:
		return 1.0 + amount
	return 1.0


## While the spirit copy is out, the real body takes more damage.
func damage_taken_multiplier() -> float:
	if technique == &"projection" and is_instance_valid(_copy):
		return amount
	return 1.0


func _tick(delta: float) -> void:
	match technique:
		&"projection":
			if _copy_left > 0.0:
				_run_copy(delta)
		&"spirit_realm_rift":
			if _rift_left > 0.0:
				_rift_left -= delta
				if _rift_left <= 0.0:
					_end_rift()
		&"spirit_sight":
			_sight_wait -= delta
			if _sight_wait <= 0.0:
				_sight_wait = 0.2
				_update_sight()


## Passive Spirit Sight: marked enemies glow with a marker you can see through
## walls, and Spirit Wisps seek them.
func _update_sight() -> void:
	var center: Vector3 = chest_of(fighter)
	var seen: Array = []
	for target: Node3D in Melee.find_targets(fighter, center, 60.0, center, true):
		if not target.get("status_effects") or not (target.status_effects as StatusEffects).has(&"spirit_mark"):
			continue
		seen.append(target)
		if not is_instance_valid(_sight_markers.get(target)):
			var marker := Label3D.new()
			marker.text = "◆"
			marker.font_size = 64
			marker.pixel_size = 0.006
			marker.modulate = SPIRIT
			marker.outline_size = 8
			marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			marker.no_depth_test = true
			target.add_child(marker)
			marker.position = Vector3.UP * 2.4
			_sight_markers[target] = marker
	for target: Variant in _sight_markers.keys():
		if target not in seen:
			if is_instance_valid(_sight_markers[target]):
				_sight_markers[target].queue_free()
			_sight_markers.erase(target)


func t_spirit_sight() -> void:
	pass
