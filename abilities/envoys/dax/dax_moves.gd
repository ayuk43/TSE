extends EnvoyMove
## Dax Ruinfire, the Detonator (Fire branch: combustion). A demolition expert
## who fires focused explosions from far away. Deadly at range, weak up close.
## Techniques: shockwave_kick, focus_shot, blast_sigil, blast_jump,
## recoil_dash, cataclysm, demolition (passive).

const BLAST := Color(1.0, 0.55, 0.15)

var _sigils: Array[Node3D] = []


func _blast(center: Vector3, radius: float, dmg: float, push: float = 6.0, lift: float = 3.0) -> Array[Node3D]:
	Vfx.burst(fighter, center, radius, Vfx.FIRE)
	Vfx.flash(fighter, center, BLAST, 9.0, radius * 4.0, 0.3)
	Vfx.particles(fighter, center, Vfx.FIRE_LIGHT, int(20 * radius), radius * 3.0, 0.5, 3.0, 0.12)
	Vfx.debris(fighter, center, Vfx.EARTH, 6, 0.2, radius)
	Player.shake_near(fighter, center, 0.1 * radius, 0.25, 14.0)
	FrozenFloor.melt_in_sphere(fighter, center, radius)
	return strike_area(center, radius, dmg, push, lift)


## F  Shockwave Kick: a kick that sends a shockwave along the floor (Reach m).
func t_shockwave_kick() -> void:
	var direction: Vector3 = aim()
	cast(0.4, 0.1)
	if not await wait(0.15):
		return
	var wave := Sweeper.create(fighter, fighter.global_position + direction * 0.8, direction, 18.0, reach / 18.0, 1.4)
	var ring_fx := Vfx.trail(wave, Vfx.FIRE, 0.35, 40, 0.3)
	ring_fx.position = Vector3.UP * 0.3
	wave.on_touch = func(target: Node3D) -> void:
		strike(target, damage, Melee.push_away(wave.global_position, target, 7.0, 4.0, direction))
		Vfx.burst(wave, target.global_position + Vector3.UP * 0.6, 0.8, Vfx.FIRE, 0.2)
	var puffs := func() -> void:
		for i in 6:
			if not is_instance_valid(wave):
				return
			Vfx.burst(wave, wave.global_position + Vector3.UP * 0.3, 0.6, Vfx.FIRE, 0.18)
			Vfx.dust(wave, wave.global_position, 0.8, 6)
			await get_tree().create_timer(reach / 18.0 / 6.0, false).timeout
	puffs.call()


## E  Focus Shot: charge Duration s without moving, then a long explosive beam
## (Reach m) that blows up where it hits.
func t_focus_shot() -> void:
	aim()
	cast(duration + 0.15, 0.0)
	var orb := Node3D.new()
	fighter.add_child(orb)
	orb.position = Vector3.UP * 1.3 + Vector3.FORWARD.rotated(Vector3.UP, fighter.rotation.y) * 0.5
	var fire := Vfx.fireball(orb, 0.05, false)
	var grow := orb.create_tween()
	grow.tween_method(func(r: float) -> void: Vfx.fireball_size(fire, r), 0.05, 0.3, duration)
	var ok: bool = await wait(duration)
	Vfx.stop_fire(orb)
	if not ok:
		return
	var from: Vector3 = hand(0.6)
	var direction: Vector3 = Aim.direction(fighter, from, reach, 6.0)
	var space := fighter.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * reach, Melee.WALL_MASK | 2 | 4, [fighter.get_rid()])
	var result: Dictionary = space.intersect_ray(query)
	var end: Vector3 = result.position if not result.is_empty() else from + direction * reach
	Vfx.beam(fighter, from, end, 0.12, BLAST, 0.35)
	Vfx.beam(fighter, from, end, 0.05, Color(1.0, 0.95, 0.8), 0.25)
	_blast(end, 2.0, damage, 8.0, 3.0)
	fighter.velocity -= direction * 4.0  # Recoil.


## C  Blast Sigil: a glowing mark on the floor that explodes when an enemy
## steps on it (Amount at a time, each lasts Duration s).
func t_blast_sigil() -> void:
	aim()
	cast(0.3, 0.5)
	var spot: Vector3 = spot_ahead(reach, 20.0)
	var sigil := Node3D.new()
	get_tree().current_scene.add_child(sigil)
	sigil.global_position = spot
	var mark := Vfx.ground_circle(fighter, spot + Vector3.UP * 0.04, 1.0, BLAST, duration, 0.6)
	if mark:
		mark.reparent(sigil)
	var light := OmniLight3D.new()
	light.light_color = BLAST
	light.light_energy = 1.2
	light.omni_range = 3.0
	sigil.add_child(light)
	light.position = Vector3.UP * 0.3
	sigil.set_meta(&"age", 0.0)
	_sigils.append(sigil)
	while _sigils.size() > maxi(int(amount), 1):
		var oldest: Node3D = _sigils.pop_front()
		if is_instance_valid(oldest):
			oldest.queue_free()
	var pulse := light.create_tween().set_loops()
	pulse.tween_property(light, "light_energy", 2.5, 0.4)
	pulse.tween_property(light, "light_energy", 0.8, 0.4)


func _tick(delta: float) -> void:
	if technique != &"blast_sigil" or _sigils.is_empty():
		return
	for sigil: Node3D in _sigils.duplicate():
		if not is_instance_valid(sigil):
			_sigils.erase(sigil)
			continue
		var age: float = sigil.get_meta(&"age") + delta
		sigil.set_meta(&"age", age)
		if age >= duration:
			_sigils.erase(sigil)
			sigil.queue_free()
			continue
		if age < 0.4:
			continue  # Arming.
		var center: Vector3 = sigil.global_position + Vector3.UP * 0.8
		if not Melee.find_targets(fighter, center, 1.2, center).is_empty():
			_sigils.erase(sigil)
			_blast(center, 2.4, damage, 7.0, 6.0)
			sigil.queue_free()


## Q  Blast Jump: an explosion under your feet throws you high (hurts enemies
## next to you).
func t_blast_jump() -> void:
	var center: Vector3 = fighter.global_position + Vector3.UP * 0.3
	_blast(center, 2.2, damage, 6.0, 4.0)
	var forward: Vector3 = fighter.input_direction()
	fighter.velocity = forward * 5.0 + Vector3.UP * reach
	fighter.start_flight(1.2)


## Shift  Recoil Dash: a small blast behind you pushes you Reach m forward.
func t_recoil_dash() -> void:
	var direction: Vector3 = dash(reach, 0.25)
	var behind: Vector3 = fighter.global_position + Vector3.UP * 0.8 - direction * 0.6
	Vfx.burst(fighter, behind, 0.8, Vfx.FIRE, 0.2)
	Vfx.particles(fighter, behind, Vfx.FIRE_LIGHT, 16, 5.0, 0.3, 0.0, 0.1, -direction, 30.0)


## R  Cataclysm: marks a big zone (Reach m radius) at the enemy; after
## Duration s it explodes for huge damage.
func t_cataclysm() -> void:
	aim()
	cast(0.5, 0.3)
	var spot: Vector3 = spot_ahead(22.0, 40.0)
	var mark := ring(spot, reach, Color(1.0, 0.3, 0.05), duration + 0.2, 0.35)
	var inner := ring(spot, reach * 0.15, Color(1.0, 0.8, 0.3), duration + 0.2, 0.6)
	if inner:
		inner.create_tween().tween_property(inner, "scale", Vector3.ONE * 6.6, duration)
	Vfx.flash(fighter, spot + Vector3.UP, BLAST, 4.0, reach * 2.0, duration)
	if not await wait(duration):
		return
	mark = null
	var center: Vector3 = spot + Vector3.UP * 0.8
	for i in 5:
		var angle: float = TAU * i / 5.0
		Vfx.burst(fighter, center + Vector3(sin(angle), 0.0, cos(angle)) * reach * 0.6, reach * 0.4, Vfx.FIRE)
	_blast(center, reach, damage, 12.0, 8.0)
	Vfx.column(fighter, spot, reach * 0.4, 8.0, Vfx.FIRE, 0.8)


## Passive Demolition: double damage to walls, ice, metal shells and other
## created objects.
func damage_against(target: Node, _hit: Hit) -> float:
	if technique == &"demolition" and (target is TerrainPiece or target is TemporaryWall):
		return 2.0
	return 1.0


func t_demolition() -> void:
	pass
