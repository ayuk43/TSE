extends EnvoyMove
## Zarek Voltane, the Stormcaller (Fire branch: lightning). A cold duelist who
## strikes from range with lightning and turns enemy attacks back on them.
## Techniques: lightning_bolt, thunder_palm, chain_lightning, redirect_stance,
## static_blink, thunder_judgement, overcharge (passive).

const BOLT_COLOR := Color(0.65, 0.8, 1.0)

var _stance_left: float = 0.0
var _stance_fx: Node3D = null


## E  Lightning Bolt: stand still and charge (Duration s), then lightning hits
## the enemy in front instantly (Reach m).
func t_lightning_bolt() -> void:
	var direction: Vector3 = aim()
	cast(duration + 0.15, 0.0)
	var spark := Crackle.new()
	spark.radius = 0.3
	fighter.add_child(spark)
	spark.position = Vector3.UP * 1.3 + Vector3.FORWARD.rotated(Vector3.UP, fighter.rotation.y) * 0.4
	glow_ball(spark, BOLT_COLOR, 0.12, 2.0)
	var ok: bool = await wait(duration)
	spark.queue_free()
	if not ok:
		return
	direction = fighter.aim_direction()
	var from: Vector3 = hand(0.5)
	var target: Node3D = target_ahead(reach, 12.0)
	var end: Vector3 = chest_of(target) if target else clear_point(from, direction, reach)
	Vfx.zap(fighter, from, end, BOLT_COLOR, 0.08, 0.3, 4)
	Vfx.flash(fighter, end, BOLT_COLOR, 10.0, 10.0, 0.2)
	Vfx.particles(fighter, end, BOLT_COLOR, 24, 6.0, 0.3, 0.0, 0.08)
	Player.shake_near(fighter, end, 0.06, 0.15, 12.0)
	if target:
		strike(target, damage, (end - from).normalized() * 3.0, EnvoyMove.overcharge(fighter, target), true)


## F  Thunder Palm: a crackling palm that knocks back and drains Amount energy.
func t_thunder_palm() -> void:
	var direction: Vector3 = aim()
	cast(0.45, 0.2)
	if not await wait(0.18):
		return
	var palm: Vector3 = fighter.global_position + Vector3.UP * 1.2 + direction * 1.1
	for i in 5:
		Vfx.zap(fighter, palm, palm + Vector3(randf_range(-1, 1), randf_range(-0.6, 0.8), randf_range(-1, 1)) * 1.4, BOLT_COLOR, 0.03, 0.15, 0)
	Vfx.burst(fighter, palm, 0.8, BOLT_COLOR, 0.2)
	Vfx.flash(fighter, palm, BOLT_COLOR, 6.0, 6.0, 0.15)
	for target: Node3D in Melee.targets_in_front(fighter, direction, 1.3, 1.2):
		strike(target, damage, Melee.push_away(fighter.global_position, target, 11.0, 3.0, direction), EnvoyMove.overcharge(fighter, target), true)
		if target is Player:
			(target as Player).energy.current = maxf((target as Player).energy.current - amount, 0.0)
			Vfx.particles(target, chest_of(target), Color(1.0, 0.85, 0.3), 14, 3.0, 0.5, 2.0, 0.06)


## C  Chain Lightning: jumps between up to Amount enemies (each jump up to 6 m).
func t_chain_lightning() -> void:
	aim()
	cast(0.35, 0.3)
	var from: Vector3 = hand(0.5)
	var current: Node3D = target_ahead(reach, 25.0)
	if current == null:
		Vfx.zap(fighter, from, clear_point(from, fighter.aim_direction(), reach * 0.6), BOLT_COLOR, 0.05, 0.2, 3)
		return
	var done: Array[Node3D] = []
	var jumps: int = maxi(int(amount), 1)
	for i in jumps:
		if current == null:
			break
		Vfx.zap(fighter, from, chest_of(current), BOLT_COLOR, 0.06, 0.25, 3)
		Vfx.flash(fighter, chest_of(current), BOLT_COLOR, 5.0, 6.0, 0.15)
		strike(current, damage, Vector3.ZERO, EnvoyMove.overcharge(fighter, current))
		done.append(current)
		from = chest_of(current)
		current = _next_in_chain(from, done)
		if not await wait(0.08):
			return


## The nearest enemy (or created object, like an ice wall) not yet struck.
func _next_in_chain(from: Vector3, done: Array[Node3D]) -> Node3D:
	var best: Node3D = null
	var best_distance: float = 6.0
	for candidate: Node3D in Melee.find_targets(fighter, from, 6.0, from):
		if candidate in done:
			continue
		var d: float = candidate.global_position.distance_to(from)
		if d < best_distance:
			best_distance = d
			best = candidate
	return best


## Q  Redirect Stance: for Duration s, enemy projectiles that come close are
## caught and fired back as lightning for Amount x their damage.
func t_redirect_stance() -> void:
	cast(duration, 0.0, &"block")
	_stance_left = duration
	_stance_fx = Node3D.new()
	fighter.add_child(_stance_fx)
	_stance_fx.position = Vector3.UP * 1.1
	var spark := Crackle.new()
	spark.radius = 1.1
	_stance_fx.add_child(spark)
	glow_ball(_stance_fx, BOLT_COLOR, 0.25, 2.5)


func _tick(delta: float) -> void:
	if technique == &"redirect_stance" and _stance_left > 0.0:
		_stance_left -= delta
		var center: Vector3 = chest_of(fighter)
		for node: Node in get_tree().current_scene.get_children():
			var bolt := node as Projectile
			if bolt == null or bolt.attacker == fighter or bolt.is_queued_for_deletion():
				continue
			if bolt.global_position.distance_to(center) > 2.6:
				continue
			_send_back(bolt)
		if _stance_left <= 0.0 and is_instance_valid(_stance_fx):
			_stance_fx.queue_free()


func _send_back(bolt: Projectile) -> void:
	var thrower: Node3D = bolt.attacker
	var power: float = bolt.damage * amount
	Vfx.burst(fighter, bolt.global_position, 0.6, BOLT_COLOR, 0.2)
	bolt.on_end = Callable()
	bolt.queue_free()
	if is_instance_valid(thrower):
		Vfx.zap(fighter, chest_of(fighter), chest_of(thrower), BOLT_COLOR, 0.08, 0.3, 4)
		Vfx.flash(fighter, chest_of(thrower), BOLT_COLOR, 8.0, 8.0, 0.2)
		var hit := Hit.new(power, fighter, Vector3.ZERO)
		hit.is_finisher = true
		for effect: StatusEffect in EnvoyMove.overcharge(fighter, thrower):
			hit.effects.append(effect)
		Hit.deliver(thrower, hit)


## Shift  Static Blink: a flash-teleport of Reach metres.
func t_static_blink() -> void:
	var start: Vector3 = chest_of(fighter)
	var spot: Vector3 = blink(reach)
	var end: Vector3 = spot + Vector3.UP * 1.1
	Vfx.zap(fighter, start, end, BOLT_COLOR, 0.07, 0.2, 2)
	Vfx.flash(fighter, start, BOLT_COLOR, 5.0, 5.0, 0.15)
	Vfx.flash(fighter, end, BOLT_COLOR, 5.0, 5.0, 0.15)
	Vfx.particles(fighter, end, BOLT_COLOR, 16, 4.0, 0.25, 0.0, 0.06)


## R  Thunder Judgement: Amount lightning bolts strike the enemy's spot from the
## sky over Duration s, Damage each.
func t_thunder_judgement() -> void:
	aim()
	cast(0.5, 0.5)
	var target: Node3D = target_ahead(reach, 40.0)
	var spot: Vector3 = spot_ahead(reach, 40.0)
	var strikes: int = maxi(int(amount), 1)
	var gap: float = duration / strikes
	Vfx.flash(fighter, chest_of(fighter), BOLT_COLOR, 8.0, 10.0, 0.4)
	for i in strikes:
		if is_instance_valid(target) and not (target is Player and (target as Player).is_knocked_out):
			spot = ground_below(target.global_position)
		var ground: Vector3 = spot + Vector3(randf_range(-0.4, 0.4), 0.0, randf_range(-0.4, 0.4))
		ring(ground, 1.6, BOLT_COLOR, 0.3, 0.6)
		Vfx.lightning(fighter, ground, 16.0)
		Player.shake_near(fighter, ground, 0.08, 0.15, 14.0)
		for victim: Node3D in Melee.find_targets(fighter, ground + Vector3.UP * 0.9, 1.8, ground + Vector3.UP * 0.9):
			strike(victim, damage, Vector3.UP * 1.0, EnvoyMove.overcharge(fighter, victim))
		if not await wait(gap):
			return


## Passive Overcharge: handled by EnvoyMove.overcharge() (every lightning hit
## calls it): Soaked or frozen enemies are also stunned for 0.5 s.
func t_overcharge() -> void:
	pass
