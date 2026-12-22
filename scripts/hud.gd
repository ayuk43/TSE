extends CanvasLayer
## On-screen UI, built in code:
##   top-left   - your fighter, health bar and ultimate energy bar
##   top-centre - the opponent's name and health (in a match)
##   bottom     - icons for E, F, C, V, Q, Shift (with cooldowns) and R (energy)
##   centre     - a small crosshair, and the combo counter while attacking

const HEALTH_COLOR := Color(0.33, 0.85, 0.42)
const HEALTH_LOW_COLOR := Color(0.95, 0.3, 0.25)
const ENERGY_COLOR := Color(0.35, 0.75, 1.0)
const ENERGY_FULL_COLOR := Color(1.0, 0.85, 0.2)
## Accent colour per element (CharacterLook.Element order: Earth, Water, Fire, Air).
const ELEMENT_ACCENTS: Array[Color] = [Color(0.8, 0.58, 0.32), Color(0.35, 0.66, 1.0), Color(1.0, 0.45, 0.2), Color(0.93, 0.95, 1.0)]
## The icons along the bottom, in order.
const ICON_SLOTS: Array[Move.Slot] = [Move.Slot.SKILL_1, Move.Slot.SKILL_2, Move.Slot.SKILL_4, Move.Slot.SKILL_5, Move.Slot.SKILL_3, Move.Slot.MOVEMENT, Move.Slot.ULTIMATE]
const SLOT_TITLES: Dictionary = {
	Move.Slot.SKILL_1: "Special 1", Move.Slot.SKILL_2: "Special 2", Move.Slot.SKILL_4: "Special 3",
	Move.Slot.SKILL_5: "Special 4", Move.Slot.SKILL_3: "Defense",
	Move.Slot.MOVEMENT: "Movement", Move.Slot.ULTIMATE: "Ultimate",
}

var _player: Player
var _name_label: Label
var _health_bar: ProgressBar
var _health_fill: StyleBoxFlat
var _health_text: Label
var _energy_bar: ProgressBar
var _energy_fill: StyleBoxFlat
var _energy_text: Label
var _status_label: Label
var _icon_row: HBoxContainer
var _icons: Array[AbilityIcon] = []
var _names: Array[Label] = []
var _combo_label: Label
var _opponent_box: VBoxContainer
var _opponent_name: Label
var _opponent_bar: ProgressBar
var _opponent_fill: StyleBoxFlat


func _ready() -> void:
	_build()
	# The Player scene puts itself in the "player" group, so we can find it here.
	_player = get_tree().get_first_node_in_group("player") as Player
	if _player:
		_build_icons.call_deferred()  # After the player has loaded its moves.
		_player.fighter_changed.connect(_build_icons)


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Top-left: you.
	var you := VBoxContainer.new()
	you.position = Vector2(24, 18)
	you.add_theme_constant_override("separation", 4)
	root.add_child(you)
	_name_label = _label(20)
	you.add_child(_name_label)
	var health := _bar(320, 22, HEALTH_COLOR)
	_health_bar = health[0]
	_health_fill = health[1]
	_health_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	you.add_child(_health_bar)
	_health_text = _label(14)
	_health_bar.add_child(_health_text)
	_health_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	_health_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_health_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var energy := _bar(260, 12, ENERGY_COLOR)
	_energy_bar = energy[0]
	_energy_fill = energy[1]
	_energy_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	you.add_child(_energy_bar)
	_energy_text = _label(13)
	you.add_child(_energy_text)
	_status_label = _label(14)
	_status_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	you.add_child(_status_label)

	# Top-centre: the opponent (hidden until there is one).
	_opponent_box = VBoxContainer.new()
	_opponent_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_opponent_box.position = Vector2(-190, 18)
	_opponent_box.custom_minimum_size.x = 380
	_opponent_box.add_theme_constant_override("separation", 4)
	_opponent_box.visible = false
	root.add_child(_opponent_box)
	_opponent_name = _label(18)
	_opponent_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_opponent_box.add_child(_opponent_name)
	var opponent := _bar(380, 18, HEALTH_LOW_COLOR)
	_opponent_bar = opponent[0]
	_opponent_fill = opponent[1]
	_opponent_box.add_child(_opponent_bar)

	# Bottom-centre: ability icons with their names above.
	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.position.y = -16
	bottom.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(bottom)
	_combo_label = _label(18)
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	bottom.add_child(_combo_label)
	_icon_row = HBoxContainer.new()
	_icon_row.add_theme_constant_override("separation", 14)
	_icon_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_child(_icon_row)

	# Crosshair.
	var cross := Label.new()
	cross.text = "+"
	cross.add_theme_font_size_override("font_size", 22)
	cross.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	cross.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	cross.add_theme_constant_override("outline_size", 4)
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.position += Vector2(-6, -18)
	root.add_child(cross)


## One icon per ability slot (E, F, Q, Shift, R), each with its name above.
func _build_icons() -> void:
	for old: Node in _icon_row.get_children():
		old.queue_free()
	_icons.clear()
	_names.clear()
	var accent: Color = ELEMENT_ACCENTS[_player.stats.element]
	for slot: Move.Slot in ICON_SLOTS:
		var move: Move = _player.get_move(slot)
		if move == null:
			continue
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 2)
		column.alignment = BoxContainer.ALIGNMENT_END
		var title := _label(12)
		title.text = "%s\n%s" % [SLOT_TITLES[slot], move.move_name]
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.custom_minimum_size.x = 96
		title.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
		column.add_child(title)
		var icon := AbilityIcon.new()
		icon.move = move
		icon.key_text = Move.KEY_NAMES[slot]
		icon.accent = ENERGY_FULL_COLOR if slot == Move.Slot.ULTIMATE else accent
		icon.is_ultimate = slot == Move.Slot.ULTIMATE
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		column.add_child(icon)
		_icon_row.add_child(column)
		_icons.append(icon)
		_names.append(title)


func _process(_delta: float) -> void:
	if _player == null:
		return
	var stats: FighterStats = _player.stats
	var accent: Color = ELEMENT_ACCENTS[stats.element]
	var element_name: String = stats.sub_element if stats.sub_element != "" else GameSettings.element_text(stats)
	_name_label.text = "%s  ·  %s" % [stats.display_name, element_name]
	_name_label.add_theme_color_override("font_color", accent)

	var health: Health = _player.health
	_health_bar.max_value = health.max_health
	_health_bar.value = health.current
	_health_fill.bg_color = HEALTH_COLOR.lerp(HEALTH_LOW_COLOR, 1.0 - health.current / health.max_health)
	_health_text.text = "%d / %d" % [ceili(health.current), ceili(health.max_health)]
	if health.shield > 0.0:
		_health_text.text += "  +%d" % ceili(health.shield)

	var energy: Energy = _player.energy
	var cost: float = _player.balance.ultimate_energy if _player.balance else energy.max_energy
	var fraction: float = clampf(energy.current / maxf(cost, 1.0), 0.0, 1.0)
	_energy_bar.max_value = 1.0
	_energy_bar.value = fraction
	var full: bool = fraction >= 1.0
	_energy_fill.bg_color = ENERGY_FULL_COLOR if full else ENERGY_COLOR
	_energy_text.text = "ULTIMATE READY - press R" if full else "Ultimate energy %d%%" % floori(fraction * 100.0)
	_energy_text.add_theme_color_override("font_color", ENERGY_FULL_COLOR if full else Color(0.8, 0.85, 0.95))
	for icon: AbilityIcon in _icons:
		icon.energy_fraction = fraction

	_status_label.text = _status_text()
	var combo: BasicCombo = _player.combo
	var basic: Move = _player.get_move(Move.Slot.BASIC)
	if not combo.is_swinging():
		_combo_label.text = ""
	elif basic is ElementCombo:
		_combo_label.text = (basic as ElementCombo).hud_status()  # The element's own combo names.
	else:
		_combo_label.text = "%s  %d / %d" % [combo.current_combo.name, combo.hit_number, combo.combo_length()]
	_update_opponent()


func _update_opponent() -> void:
	var opponent := get_tree().get_first_node_in_group(&"opponent") as Player
	_opponent_box.visible = opponent != null
	if opponent == null:
		return
	var element_name: String = opponent.stats.sub_element if opponent.stats.sub_element != "" else GameSettings.element_text(opponent.stats)
	_opponent_name.text = "%s  ·  %s   %d / %d" % [opponent.stats.display_name, element_name, ceili(opponent.health.current), ceili(opponent.health.max_health)]
	_opponent_name.add_theme_color_override("font_color", ELEMENT_ACCENTS[opponent.stats.element])
	_opponent_bar.max_value = opponent.health.max_health
	_opponent_bar.value = opponent.health.current


## Knocked out / effects on you / active abilities, in one line.
func _status_text() -> String:
	if _player.is_knocked_out:
		return "Knocked out"
	var parts: Array[String] = []
	if _player.is_blocking:
		parts.append("Blocking")
	if _player.actions and _player.tuning:
		parts.append("Dodge %d/%d" % [_player.actions.dodges_ready(), _player.tuning.dodge_charges])
		if _player.actions.damage_multiplier() > 1.0:
			parts.append("COUNTER +%d%%" % roundi(_player.tuning.perfect_counter_bonus * 100.0))
	var own_effects: String = _player.status_effects.label_text()
	if own_effects != "":
		parts.append(own_effects)
	for move: Move in _player.moves:
		if move.has_method("status_text"):
			var text: String = move.status_text()
			if text != "":
				parts.append(text)
	return "  ·  ".join(parts)


func _label(size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08))
	label.add_theme_constant_override("outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## A rounded bar; returns [bar, its fill style] so the colour can change.
func _bar(width: float, height: float, color: Color) -> Array:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(width, height)
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.05, 0.06, 0.09, 0.8)
	back.set_corner_radius_all(4)
	back.set_border_width_all(1)
	back.border_color = Color(1, 1, 1, 0.15)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", fill)
	return [bar, fill]
