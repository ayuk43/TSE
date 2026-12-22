class_name ResultScreen
extends CanvasLayer
## The end-of-match screen: VICTORY or DEFEAT, who beat whom, and buttons to
## fight again or go back to the main menu. Shown by the match manager.

const MENU_SCENE: String = "res://ui/main_menu.tscn"
const WIN_COLOR := Color(1.0, 0.82, 0.3)
const LOSE_COLOR := Color(0.95, 0.3, 0.25)


static func show_result(near: Node, won: bool, winner_name: String, loser_name: String) -> ResultScreen:
	var screen := ResultScreen.new()
	screen.layer = 10
	near.get_tree().current_scene.add_child(screen)
	screen._build(won, winner_name, loser_name)
	return screen


func _build(won: bool, winner_name: String, loser_name: String) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var accent: Color = WIN_COLOR if won else LOSE_COLOR

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.04, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	dim.add_child(box)

	var title := _label("VICTORY" if won else "DEFEAT", 110, accent)
	box.add_child(title)
	var line := ColorRect.new()
	line.color = accent
	line.custom_minimum_size = Vector2(420, 3)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(line)
	box.add_child(_label("%s defeated %s" % [winner_name, loser_name], 24, Color(0.9, 0.91, 0.95)))
	var gap := Control.new()
	gap.custom_minimum_size.y = 26
	box.add_child(gap)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	var again := _button("Fight again", accent, true)
	again.pressed.connect(func() -> void: get_tree().reload_current_scene())
	row.add_child(again)
	var menu := _button("Main menu", Color(0.7, 0.72, 0.8), false)
	menu.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	row.add_child(menu)
	menu.grab_focus()

	# Fade and drop in.
	dim.modulate.a = 0.0
	title.pivot_offset = Vector2(200, 60)
	title.scale = Vector2.ONE * 1.4
	var tween := create_tween().set_parallel(true)
	tween.tween_property(dim, "modulate:a", 1.0, 0.4)
	tween.tween_property(title, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("outline_size", 10 if size > 60 else 4)
	return label


func _button(text: String, accent: Color, filled: bool) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(200, 54)
	button.add_theme_font_size_override("font_size", 20)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, Color.WHITE)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(10)
		style.set_border_width_all(2)
		style.border_color = accent
		var strength: float = 0.85 if filled else 0.12
		if state == "hover":
			strength += 0.15
			style.shadow_color = Color(accent, 0.5)
			style.shadow_size = 12
		elif state == "focus":
			style.draw_center = false
		style.bg_color = Color(accent, strength)
		button.add_theme_stylebox_override(state, style)
	return button
