extends CanvasLayer
## On-screen UI. Every frame it reads the player's health, energy and status,
## and shows each move slot (key, name, Ready / cooldown) along the bottom.

const ENERGY_COLOR := Color(0.35, 0.75, 1.0)
const ENERGY_FULL_COLOR := Color(1.0, 0.85, 0.2)
const READY_COLOR := Color(1.0, 1.0, 1.0)
const WAITING_COLOR := Color(0.62, 0.62, 0.66)
const HIGHLIGHT_COLOR := Color(1.0, 0.72, 0.25)

var _player: Player
var _energy_fill: StyleBoxFlat
var _slot_labels: Dictionary = {}  # Move -> Label

@onready var _health_label: Label = $Margin/VBox/HealthLabel
@onready var _health_bar: ProgressBar = $Margin/VBox/HealthBar
@onready var _energy_label: Label = $Margin/VBox/EnergyLabel
@onready var _energy_bar: ProgressBar = $Margin/VBox/EnergyBar
@onready var _status_label: Label = $Margin/VBox/StatusLabel
@onready var _slot_bar: HBoxContainer = $SlotBar


func _ready() -> void:
	# The Player scene puts itself in the "player" group, so we can find it here.
	_player = get_tree().get_first_node_in_group("player") as Player
	# Own copy of the bar style, so we can turn it gold when the ultimate is ready.
	_energy_fill = (_energy_bar.get_theme_stylebox("fill") as StyleBoxFlat).duplicate()
	_energy_bar.add_theme_stylebox_override("fill", _energy_fill)
	if _player:
		_build_slot_bar.call_deferred()  # After the player has loaded its moves.


## One three-line label per move: key / name / "Ready" or cooldown.
func _build_slot_bar() -> void:
	for move: Move in _player.moves:
		var label := Label.new()
		label.custom_minimum_size = Vector2(112, 0)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_outline_color", Color(0.08, 0.08, 0.1))
		label.add_theme_constant_override("outline_size", 6)
		label.add_theme_font_size_override("font_size", 14)
		_slot_bar.add_child(label)
		_slot_labels[move] = label


func _process(_delta: float) -> void:
	if _player == null:
		return

	var health: Health = _player.health
	_health_label.text = "Health: %d / %d" % [ceili(health.current), ceili(health.max_health)]
	_health_bar.max_value = health.max_health
	_health_bar.value = health.current

	var energy: Energy = _player.energy
	_energy_bar.max_value = energy.max_energy
	_energy_bar.value = energy.current
	if energy.is_full():
		_energy_label.text = "Energy: FULL - ultimate ready (F)"
		_energy_fill.bg_color = ENERGY_FULL_COLOR
	else:
		_energy_label.text = "Energy: %d / %d" % [floori(energy.current), roundi(energy.max_energy)]
		_energy_fill.bg_color = ENERGY_COLOR

	_status_label.text = _status_text()

	for move: Move in _slot_labels:
		var label: Label = _slot_labels[move]
		var status: String = move.hud_status()
		label.text = "%s\n%s\n%s" % [Move.KEY_NAMES[move.slot], move.move_name, status]
		var color: Color = READY_COLOR
		if status.begins_with("ACTIVE") or status.begins_with("Active") or status.begins_with("Rebirth"):
			color = HIGHLIGHT_COLOR
		elif move.slot == Move.Slot.ULTIMATE and status == "Ready":
			color = ENERGY_FULL_COLOR
		elif status != "Ready" and not status.begins_with("Hit") and move.slot != Move.Slot.PASSIVE:
			color = WAITING_COLOR
		label.add_theme_color_override("font_color", color)


## Knocked out / effects on you / active passive, in one line.
func _status_text() -> String:
	if _player.is_knocked_out:
		return "Knocked out - getting back up..."
	var parts: Array[String] = []
	var own_effects: String = _player.status_effects.label_text()
	if own_effects != "":
		parts.append(own_effects)
	var passive: Move = _player.get_move(Move.Slot.PASSIVE)
	if passive and passive.has_method("is_active") and passive.is_active():
		parts.append("%s: damage +%d%%" % [passive.move_name, roundi((_player.damage_multiplier() - 1.0) * 100.0)])
	var ultimate: Move = _player.get_move(Move.Slot.ULTIMATE)
	if ultimate and ultimate.has_method("is_revive_ready") and ultimate.is_revive_ready():
		parts.append("Rebirth ready: you'll revive if knocked out")
	return "  ·  ".join(parts)
