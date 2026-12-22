extends Node
## Runs a match in the arena: you (the element picked in the main menu) against
## a computer opponent of a different element. A short countdown, then fight;
## when someone's health reaches zero the Victory / Defeat screen appears.
## Add this node to an arena scene that has a Player and Spawns/SpawnNorth.

const PLAYER_SCENE: String = "res://scenes/player.tscn"
const MENU_SCENE: String = "res://ui/main_menu.tscn"

## Removes the training dummies from the arena (they're for practice).
@export var remove_dummies: bool = true
## Seconds of "3, 2, 1, FIGHT!" before anyone can move.
@export var countdown: float = 2.4

var _player: Player
var _opponent: Player
var _over: bool = false
var _banner: Label


func _ready() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if _player == null:
		return
	if GameSettings.practice:
		_start_practice()
		return
	if remove_dummies:
		for node: Node in get_parent().get_children():
			if node.name.begins_with("Dummy"):
				node.queue_free()
	_player.respawns = false
	_player.allow_training_keys = false
	_player.defeated.connect(_on_defeated.bind(false))
	_spawn_opponent()
	_build_banner()
	_run_countdown()


func _spawn_opponent() -> void:
	var options: Array[FighterStats] = []
	for path: String in GameSettings.FIGHTERS:
		var stats := load(path) as FighterStats
		if stats and stats.element != _player.stats.element:
			options.append(stats)
	_opponent = (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	var brain := BotBrain.new()
	brain.name = "BotBrain"
	_opponent.add_child(brain)
	_opponent.stats = options.pick_random()
	_opponent.respawns = false
	_opponent.allow_training_keys = false
	_opponent.add_to_group(&"opponent")
	var spawn: Node3D = get_parent().get_node_or_null("Spawns/SpawnNorth")
	get_parent().add_child.call_deferred(_opponent)
	await _opponent.ready
	if spawn:
		_opponent.global_position = spawn.global_position
	_opponent.face((_player.global_position - _opponent.global_position).normalized())
	_opponent.defeated.connect(_on_defeated.bind(true))
	_opponent.frozen = true


## Practice: keep the dummies, let Tab switch fighters, no opponent and no
## countdown. Esc goes back to the main menu.
func _start_practice() -> void:
	_player.respawns = true
	_player.allow_training_keys = true
	# Tab goes through every envoy, starting after the one you picked.
	var roster: Array[FighterStats] = []
	for path: String in GameSettings.FIGHTERS:
		var stats := load(path) as FighterStats
		if stats:
			roster.append(stats)
	_player.training_roster = roster
	_player.global_position = Vector3(0.0, 0.0, 5.0)
	_player.face(Vector3.FORWARD)
	_build_banner()
	_show_banner("PRACTICE", Color(0.6, 0.9, 1.0))
	var help := Label.new()
	help.text = "Tab: switch envoy    Two elements on a dummy within 2 s = reaction    Esc: menu"
	help.set_anchors_preset(Control.PRESET_CENTER_TOP)
	help.grow_horizontal = Control.GROW_DIRECTION_BOTH
	help.position.y += 96.0
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.add_theme_font_size_override("font_size", 16)
	help.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08))
	help.add_theme_constant_override("outline_size", 6)
	_banner.get_parent().add_child(help)
	await get_tree().create_timer(1.2, false).timeout
	_banner.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if GameSettings.practice and event is InputEventKey and event.pressed and not event.echo 			and (event as InputEventKey).keycode == KEY_ESCAPE:
		GameSettings.practice = false
		get_tree().change_scene_to_file(MENU_SCENE)


func _run_countdown() -> void:
	_player.frozen = true
	var steps: Array[String] = ["3", "2", "1"]
	for text: String in steps:
		_show_banner(text, Color(1, 1, 1))
		await get_tree().create_timer(countdown / 3.0, false).timeout
	_show_banner("FIGHT!", Color(1.0, 0.8, 0.3))
	_player.frozen = false
	if is_instance_valid(_opponent):
		_opponent.frozen = false
	await get_tree().create_timer(0.7, false).timeout
	_banner.visible = false


func _on_defeated(player_won: bool) -> void:
	if _over:
		return
	_over = true
	for fighter: Player in [_player, _opponent]:
		if is_instance_valid(fighter):
			fighter.frozen = true
			if fighter.controller:
				fighter.controller.enabled = false
	await get_tree().create_timer(1.6, false).timeout  # Let the fall play.
	var winner: Player = _player if player_won else _opponent
	var loser: Player = _opponent if player_won else _player
	ResultScreen.show_result(self, player_won, winner.stats.display_name, loser.stats.display_name)


# ---------------------------------------------------------------- countdown text

func _build_banner() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_banner = Label.new()
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_font_size_override("font_size", 96)
	_banner.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08))
	_banner.add_theme_constant_override("outline_size", 16)
	layer.add_child(_banner)


func _show_banner(text: String, color: Color) -> void:
	_banner.visible = true
	_banner.text = text
	_banner.add_theme_color_override("font_color", color)
	_banner.pivot_offset = _banner.size / 2.0
	_banner.scale = Vector2.ONE * 1.6
	_banner.modulate.a = 0.0
	var tween := _banner.create_tween().set_parallel(true)
	tween.tween_property(_banner, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_banner, "modulate:a", 1.0, 0.15)
