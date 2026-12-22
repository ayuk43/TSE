class_name Blind
extends StatusEffect
## The target can't see well: a human player's screen fogs over (then clears),
## and a computer opponent loses track of you and stops attacking.
## A light one (strength < 0.6, e.g. sand in the air) only dusts the screen:
## it is "Dusty", and bots still fight.

var _fog: CanvasLayer = null
var _start: float = 1.0
var color: Color = Color(0.9, 0.92, 0.94)
var strength: float = 0.9


func _init(p_source: Node3D = null, p_duration: float = 1.5, p_color: Color = Color(0.9, 0.92, 0.94), p_strength: float = 0.9) -> void:
	id = &"blind" if p_strength >= 0.6 else &"dusty"
	source = p_source
	time_left = p_duration
	_start = p_duration
	color = p_color
	strength = p_strength


func on_added(target: Node) -> void:
	# Only the human player (who has no bot controller) gets the screen fog.
	if target is Player and (target as Player).controller == null:
		_fog = CanvasLayer.new()
		_fog.layer = 4
		var rect := ColorRect.new()
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.color = Color(color, strength)
		_fog.add_child(rect)
		target.add_child(_fog)


func merge(incoming: StatusEffect) -> void:
	super(incoming)
	_start = maxf(_start, time_left)


func tick(target: Node, delta: float) -> void:
	super(target, delta)
	if is_instance_valid(_fog):
		# Thick at first, clearing toward the end.
		var rect := _fog.get_child(0) as ColorRect
		rect.color.a = strength * clampf(time_left / _start, 0.0, 1.0) ** 0.5


func on_removed(_target: Node) -> void:
	if is_instance_valid(_fog):
		_fog.queue_free()
	_fog = null


func label() -> String:
	return "Blinded" if id == &"blind" else "Dusty"
