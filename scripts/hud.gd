extends CanvasLayer
## Minimal on-screen UI. Every frame it reads the player's health and
## ability cooldown and updates the labels and bars.

var _player: Player

@onready var _health_label: Label = $Margin/VBox/HealthLabel
@onready var _health_bar: ProgressBar = $Margin/VBox/HealthBar
@onready var _ability_label: Label = $Margin/VBox/AbilityLabel
@onready var _cooldown_bar: ProgressBar = $Margin/VBox/CooldownBar


func _ready() -> void:
	# The Player scene puts itself in the "player" group, so we can find it here.
	_player = get_tree().get_first_node_in_group("player") as Player


func _process(_delta: float) -> void:
	if _player == null:
		return

	_health_label.text = "Health: %d / %d" % [ceili(_player.health), ceili(_player.max_health)]
	_health_bar.max_value = _player.max_health
	_health_bar.value = _player.health

	if _player.cooldown_left > 0.0:
		_ability_label.text = "Fire Bolt: %.1fs" % _player.cooldown_left
		_cooldown_bar.value = 1.0 - _player.cooldown_left / _player.ability_cooldown
	else:
		_ability_label.text = "Fire Bolt: Ready"
		_cooldown_bar.value = 1.0
