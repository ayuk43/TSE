extends CanvasLayer
## Minimal on-screen UI. Every frame it reads the player's health, Fire Bolt
## cooldown, energy and combo step and updates the labels and bars.

const ENERGY_COLOR := Color(0.35, 0.75, 1.0)
const ENERGY_FULL_COLOR := Color(1.0, 0.85, 0.2)

var _player: Player
var _energy_fill: StyleBoxFlat

@onready var _health_label: Label = $Margin/VBox/HealthLabel
@onready var _health_bar: ProgressBar = $Margin/VBox/HealthBar
@onready var _ability_label: Label = $Margin/VBox/AbilityLabel
@onready var _cooldown_bar: ProgressBar = $Margin/VBox/CooldownBar
@onready var _energy_label: Label = $Margin/VBox/EnergyLabel
@onready var _energy_bar: ProgressBar = $Margin/VBox/EnergyBar
@onready var _slots_label: Label = $Margin/VBox/SlotsLabel


func _ready() -> void:
	# The Player scene puts itself in the "player" group, so we can find it here.
	_player = get_tree().get_first_node_in_group("player") as Player
	# Own copy of the bar style, so we can turn it gold when the ultimate is ready.
	_energy_fill = (_energy_bar.get_theme_stylebox("fill") as StyleBoxFlat).duplicate()
	_energy_bar.add_theme_stylebox_override("fill", _energy_fill)


func _process(_delta: float) -> void:
	if _player == null:
		return

	var health: Health = _player.health
	_health_label.text = "Health: %d / %d" % [ceili(health.current), ceili(health.max_health)]
	_health_bar.max_value = health.max_health
	_health_bar.value = health.current

	var cooldowns: Cooldowns = _player.cooldowns
	if cooldowns.is_ready(&"skill_1"):
		_ability_label.text = "Q  Fire Bolt: Ready"
		_cooldown_bar.value = 1.0
	else:
		_ability_label.text = "Q  Fire Bolt: %.1fs" % cooldowns.time_left(&"skill_1")
		_cooldown_bar.value = 1.0 - cooldowns.fraction_left(&"skill_1")

	var energy: Energy = _player.energy
	_energy_bar.max_value = energy.max_energy
	_energy_bar.value = energy.current
	if energy.is_full():
		_energy_label.text = "Energy: FULL - ultimate ready (F, move arrives in Stage 4)"
		_energy_fill.bg_color = ENERGY_FULL_COLOR
	else:
		_energy_label.text = "Energy: %d / %d" % [floori(energy.current), roundi(energy.max_energy)]
		_energy_fill.bg_color = ENERGY_COLOR

	var combo: BasicCombo = _player.combo
	var step: int = (combo.current_index if combo.is_swinging() else combo.next_index) + 1
	_slots_label.text = "Left click  Combo: hit %d of 3" % step
