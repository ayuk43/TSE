class_name BotBrain
extends Node
## A computer opponent. Add it as a child named "BotBrain" of a Player scene
## (before the Player enters the tree) and that fighter plays itself: it keeps
## a good distance for its element, circles, uses its combo, specials, defense,
## movement and ultimate. It reads the same moves and cooldowns as you.

## How often it makes a decision (seconds). Lower = sharper.
@export var think_interval: float = 0.15
## Chance per decision to use a ready special when in range (0..1).
@export var special_chance: float = 0.35
## Chance to react to an incoming projectile with its defense (0..1).
@export var defend_chance: float = 0.6
## Chance to dodge when the opponent swings up close or a projectile comes (0..1).
@export var dodge_chance: float = 0.3
## Chance to open with a launcher (back + attack) when right up close (0..1).
@export var launcher_chance: float = 0.15

## Preferred distance, special range and ultimate range per element
## (CharacterLook.Element order: Earth, Water, Fire, Air).
const STYLE: Dictionary = {
	CharacterLook.Element.EARTH: {"keep": 4.0, "attack": 7.0, "special": 11.0, "ultimate": 11.0},
	CharacterLook.Element.WATER: {"keep": 2.6, "attack": 3.6, "special": 11.0, "ultimate": 4.5},
	CharacterLook.Element.FIRE: {"keep": 5.0, "attack": 8.0, "special": 14.0, "ultimate": 22.0},
	CharacterLook.Element.AIR: {"keep": 5.5, "attack": 9.0, "special": 16.0, "ultimate": 8.0},
}

## Distances for fighters with their own AI style (FighterStats.ai_style):
## CLOSE = tanks and brawlers, MID = all-rounders and supports, RANGED = casters.
const AI_STYLES: Dictionary = {
	FighterStats.AiStyle.CLOSE: {"keep": 1.8, "attack": 3.5, "special": 9.0, "ultimate": 5.0},
	FighterStats.AiStyle.MID: {"keep": 4.0, "attack": 6.0, "special": 13.0, "ultimate": 6.0},
	FighterStats.AiStyle.RANGED: {"keep": 9.0, "attack": 12.0, "special": 18.0, "ultimate": 20.0},
}

var enabled: bool = true

var _fighter: Player
var _target: Player
var _move: Vector3 = Vector3.ZERO
var _aim: Vector3 = Vector3.FORWARD
var _think: float = 0.0
var _strafe: float = 1.0
var _strafe_time: float = 0.0
var _jump_time: float = 0.0
var _stuck_time: float = 0.0
var _detour_time: float = 0.0
var _chain: StringName = &"basic_attack"  ## The combo it's doing (J, Z or X).


func _ready() -> void:
	_fighter = get_parent() as Player


# ---------------------------------------------------------------- what the Player asks

func move_direction() -> Vector3:
	return _move if enabled else Vector3.ZERO


func aim_direction() -> Vector3:
	return _aim


func wants_jump() -> bool:
	return enabled and _jump_time > 0.0


func wants_block() -> bool:
	return false


# ---------------------------------------------------------------- thinking

func _physics_process(delta: float) -> void:
	_jump_time = maxf(_jump_time - delta, 0.0)
	if not enabled or _fighter == null or _fighter.is_knocked_out:
		_move = Vector3.ZERO
		return
	if _target == null or not is_instance_valid(_target):
		_target = get_tree().get_first_node_in_group(&"player") as Player
		if _target == null:
			return
	var to: Vector3 = _target.global_position - _fighter.global_position
	to.y = 0.0
	var distance: float = to.length()
	if distance > 0.05:
		_aim = to / distance
	_steer(distance, delta)
	if _fighter.status_effects.has(&"blind"):
		# Blinded (Steam Burst): stumbles about and can't find you to attack.
		var wobble: float = Time.get_ticks_msec() / 400.0
		_move = Vector3(sin(wobble), 0.0, cos(wobble * 0.7)).normalized() * 0.5
		return
	_think -= delta
	if _think <= 0.0:
		_think = think_interval * randf_range(0.8, 1.3)
		if not _target.is_knocked_out:
			_decide(distance)


## Close in, back off, or circle the opponent at the element's favourite range.
func _steer(distance: float, delta: float) -> void:
	var style: Dictionary = _style()
	_strafe_time -= delta
	if _strafe_time <= 0.0:
		_strafe_time = randf_range(1.2, 2.8)
		_strafe = [-1.0, 1.0, 0.0].pick_random()
	var side: Vector3 = _aim.cross(Vector3.UP) * _strafe
	if distance > style.keep + 1.0:
		_move = (_aim + side * 0.3).normalized()
	elif distance < style.keep - 1.2:
		_move = (-_aim + side * 0.5).normalized()
	else:
		_move = side
	if _target.is_knocked_out:
		_move = Vector3.ZERO
		return
	_unstick(delta)


## Blocked by a pillar or wall? Hop and go round it sideways for a moment.
func _unstick(delta: float) -> void:
	if _detour_time > 0.0:
		_detour_time -= delta
		_move = (_move * 0.3 + _aim.cross(Vector3.UP) * _strafe).normalized()
		return
	var speed := Vector2(_fighter.velocity.x, _fighter.velocity.z).length()
	if _move.length() > 0.5 and speed < 0.5 and _fighter.can_act() and not _fighter.is_busy():
		_stuck_time += delta
	else:
		_stuck_time = 0.0
	if _stuck_time > 0.5:
		_stuck_time = 0.0
		_detour_time = 1.2
		_strafe = -1.0 if randf() < 0.5 else 1.0
		_jump_time = 0.2


func _decide(distance: float) -> void:
	var style: Dictionary = _style()
	# Ultimate as soon as it's ready and the opponent is in reach.
	if distance <= style.ultimate and _use(Move.Slot.ULTIMATE):
		return
	# Defense against an incoming projectile, or when cornered up close.
	if _projectile_incoming() and randf() < defend_chance and _use(Move.Slot.SKILL_3):
		return
	# Dodge sideways from a swing up close, or a projectile the defense missed.
	var threatened: bool = (distance < 3.5 and _target.is_busy()) or _projectile_incoming()
	if threatened and randf() < dodge_chance and _fighter.actions.try_dodge(_aim.cross(Vector3.UP) * _strafe if _strafe != 0.0 else -_aim):
		return
	# A launcher landed: jump after the enemy, then the aerial chain.
	if _fighter.actions.follow_jump_ready():
		_jump_time = 0.2
		return
	if distance < 3.0 and randf() < 0.15 and _use(Move.Slot.SKILL_3):
		return
	# Close a big gap with the movement ability.
	if distance > style.special + 3.0 and randf() < 0.4 and _use(Move.Slot.MOVEMENT):
		return
	# Specials when in range. Envoys use every skill as soon as it's ready.
	var envoy: bool = _fighter.stats.tuning_id != &""
	if distance <= style.special and (envoy or randf() < special_chance):
		var skills: Array = [Move.Slot.SKILL_1, Move.Slot.SKILL_2, Move.Slot.SKILL_4, Move.Slot.SKILL_5]
		if envoy:
			skills.append(Move.Slot.SKILL_3)
		skills.shuffle()
		for slot: Move.Slot in (skills if envoy else [skills[0]]):
			var move: Move = _fighter.get_move(slot)
			if move and _in_range(move, distance) and _use(slot):
				return
	# Combo when close enough (pressing often keeps the combo going).
	if distance <= style.attack:
		var combo := _fighter.get_move(Move.Slot.BASIC) as ComboAttack
		if combo:
			# Pick a combo (J, Z or X) when starting one and stick with it.
			# Z and X are close-range, so only start those when right up close.
			if not _fighter.combo.is_swinging():
				_chain = [&"basic_attack", &"combo_kicks", &"combo_brawler"].pick_random() if distance < 2.2 else &"basic_attack"
				if distance < 1.6 and _fighter.is_on_floor() and randf() < launcher_chance:
					_move = -_aim  # Holding back + attack = launcher.
			combo.use_combo(_chain)
	# Now and then hop.
	if randf() < 0.03 and _fighter.is_on_floor():
		_jump_time = 0.2


## This fighter's distances: its own AI style, else its element's.
func _style() -> Dictionary:
	var own: int = _fighter.stats.ai_style
	return AI_STYLES[own] if AI_STYLES.has(own) else STYLE[_fighter.stats.element]


## False for a damaging envoy move whose reach is shorter than the distance.
func _in_range(move: Move, distance: float) -> bool:
	var envoy_move := move as EnvoyMove
	if envoy_move == null or envoy_move.damage <= 0.0 or envoy_move.reach <= 0.0:
		return true
	return distance <= envoy_move.reach + 1.0


func _use(slot: Move.Slot) -> bool:
	var move: Move = _fighter.get_move(slot)
	if move == null:
		return false
	_fighter.face(_aim)
	return move.use()


## True if one of the opponent's projectiles is flying at us and close.
func _projectile_incoming() -> bool:
	for node: Node in get_tree().current_scene.get_children():
		var bolt := node as Projectile
		if bolt == null or bolt.attacker == _fighter:
			continue
		var to_me: Vector3 = _fighter.global_position + Vector3.UP - bolt.global_position
		if to_me.length() < 7.0 and bolt.direction.dot(to_me.normalized()) > 0.8:
			return true
	return false
