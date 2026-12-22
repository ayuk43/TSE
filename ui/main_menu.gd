extends Control
## The main menu (the first scene the game opens). A row of tabs across the
## top - Play, Character, Controls, Settings - and one section shown at a time,
## fading between them. Everything is built in code below, so the look is easy
## to change in one place: colours are in ELEMENT_ACCENTS / TAB_ACCENTS, text
## sizes in the _label() calls.

const ARENA_SCENE: String = "res://arena/colosseum.tscn"
const PLAYER_MODEL: String = "res://assets/characters/x_bot/x_bot.fbx"
const GUARD_POSE: Array = ["res://assets/animations/attacks/boxing.fbx", 0.05]

## Accent colour per element (CharacterLook.Element order: Earth, Water, Fire, Air).
const ELEMENT_ACCENTS: Dictionary = {
	CharacterLook.Element.EARTH: Color(0.72, 0.5, 0.28),
	CharacterLook.Element.WATER: Color(0.3, 0.62, 1.0),
	CharacterLook.Element.FIRE: Color(0.98, 0.36, 0.22),
	CharacterLook.Element.AIR: Color(0.93, 0.95, 1.0),
}
const ELEMENT_NAMES: Dictionary = {
	CharacterLook.Element.EARTH: "Earth", CharacterLook.Element.WATER: "Water",
	CharacterLook.Element.FIRE: "Fire", CharacterLook.Element.AIR: "Air",
}
const TABS: Array[String] = ["Play", "Character", "Controls", "Settings"]
## Each tab's accent: Play = fire, Character = water, Controls = earth, Settings = air.
const TAB_ACCENTS: Array[Color] = [Color(0.98, 0.36, 0.22), Color(0.3, 0.62, 1.0), Color(0.72, 0.5, 0.28), Color(0.93, 0.95, 1.0)]

## [action, what it does] for the Controls tab, grouped. Keys are read from
## the Input Map, so they stay right if you rebind them.
const CONTROLS: Array = [
	["Movement", [
		["move_forward", "Move forward"], ["move_back", "Move back"],
		["move_left", "Move left"], ["move_right", "Move right"],
		["jump", "Jump (hold while hovering / gliding to rise)"],
		["movement_skill", "Movement ability (each element has its own)"],
	]],
	["Combat", [
		["basic_attack", "Combo: 3-4 hits (press again near the end of each hit)"],
		["combo_kicks", "Second combo (kicks; each element bends its own)"],
		["combo_brawler", "Third combo (close-up power hits; each element bends its own)"],
		["block", "Block (hold)"],
	]],
	["Element abilities", [
		["skill_1", "Special 1"], ["skill_2", "Special 2"], ["skill_4", "Special 3"], ["skill_5", "Special 4"],
		["skill_3", "Defense move"],
		["ultimate", "Ultimate (fills by dealing and taking damage)"],
	]],
	["Other", [
		["release_mouse", "Free the mouse (click to aim again)"],
		["training_switch_fighter", "Switch fighter (practice)"],
		["training_self_damage", "Hurt yourself a little (practice)"],
	]],
]

const BG := Color(0.035, 0.04, 0.06)
const PANEL := Color(0.07, 0.08, 0.11, 0.82)
const TEXT := Color(0.9, 0.91, 0.94)
const DIM := Color(0.58, 0.6, 0.68)

var _fighters: Array[FighterStats] = []
var _tab_buttons: Array[Button] = []
var _sections: Array[Control] = []
var _current_tab: int = -1
var _content_panel: PanelContainer
var _content_style: StyleBoxFlat
var _background: ColorRect
var _fade: ColorRect
var _busy: bool = false      # A tab fade is running.
var _leaving: bool = false   # Play was pressed; the arena is loading.

# Character tab
var _cards: Array[Button] = []
var _preview_pivot: Node3D
var _preview_model: Node3D
var _preview_body: StandardMaterial3D
var _preview_joints: StandardMaterial3D
var _preview_light: OmniLight3D
var _info_name: Label
var _info_title: Label
var _info_role: Label
var _info_health: ProgressBar
var _info_speed: ProgressBar
var _info_moves: Label
var _play_fighter: Label
var _play_element: Label

# Settings tab
var _volume_label: Label


func _ready() -> void:
	GameSettings.load_settings()
	GameSettings.ensure_input_actions()
	GameSettings.apply(get_viewport())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for path: String in GameSettings.FIGHTERS:
		var stats := load(path) as FighterStats
		if stats:
			_fighters.append(stats)
	if GameSettings.selected_fighter == null and not _fighters.is_empty():
		GameSettings.selected_fighter = _fighters[0]
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	_select_fighter(GameSettings.selected_fighter)
	_show_tab(0, false)
	# Fade in from black.
	_fade.modulate.a = 1.0
	create_tween().tween_property(_fade, "modulate:a", 0.0, 0.6)


func _process(delta: float) -> void:
	if _preview_pivot and _sections.size() > 1 and _sections[1].visible:
		_preview_pivot.rotate_y(delta * 0.5)  # Slow turntable.


# ---------------------------------------------------------------- layout

func _build() -> void:
	_background = ColorRect.new()
	_background.set_anchors_preset(Control.PRESET_FULL_RECT)
	var shader_material := ShaderMaterial.new()
	shader_material.shader = load("res://ui/menu_background.gdshader")
	_background.material = shader_material
	_background.color = BG
	add_child(_background)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 64)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_bottom", 36)
	add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	margin.add_child(column)

	# Title and tabs on one row.
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 40)
	column.add_child(header)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", -4)
	header.add_child(titles)
	titles.add_child(_label("THE SPIRIT ENVOY", 38, TEXT))
	titles.add_child(_label("Four elements. One arena.", 15, DIM))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	tab_row.alignment = BoxContainer.ALIGNMENT_END
	tab_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(tab_row)
	for i in TABS.size():
		var tab := _make_tab_button(TABS[i], TAB_ACCENTS[i])
		tab.pressed.connect(_show_tab.bind(i))
		tab_row.add_child(tab)
		_tab_buttons.append(tab)

	# Thin line under the header, in the four element colours.
	var stripe := HBoxContainer.new()
	stripe.add_theme_constant_override("separation", 0)
	stripe.custom_minimum_size.y = 2
	column.add_child(stripe)
	for element: int in [CharacterLook.Element.WATER, CharacterLook.Element.EARTH, CharacterLook.Element.FIRE, CharacterLook.Element.AIR]:
		var part := ColorRect.new()
		part.color = ELEMENT_ACCENTS[element] * Color(1, 1, 1, 0.7)
		part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stripe.add_child(part)

	# The section area.
	_content_panel = PanelContainer.new()
	_content_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_style = StyleBoxFlat.new()
	_content_style.bg_color = PANEL
	_content_style.set_corner_radius_all(14)
	_content_style.set_border_width_all(1)
	_content_style.border_color = TAB_ACCENTS[0] * Color(1, 1, 1, 0.35)
	_content_style.set_content_margin_all(32)
	_content_style.shadow_color = Color(0, 0, 0, 0.45)
	_content_style.shadow_size = 18
	_content_panel.add_theme_stylebox_override("panel", _content_style)
	column.add_child(_content_panel)

	_sections = [_build_play(), _build_character(), _build_controls(), _build_settings()]
	for section: Control in _sections:
		section.visible = false
		_content_panel.add_child(section)

	column.add_child(_label("Tip: in the arena, Esc frees the mouse.", 13, DIM * Color(1, 1, 1, 0.8)))

	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)


func _build_play() -> Control:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	box.add_child(_label("READY TO FIGHT AS", 15, DIM, HORIZONTAL_ALIGNMENT_CENTER))
	_play_fighter = _label("", 46, TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(_play_fighter)
	_play_element = _label("", 18, DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_play_element.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_play_element)
	var gap := Control.new()
	gap.custom_minimum_size.y = 24
	box.add_child(gap)
	var play := _make_button("ENTER THE ARENA", TAB_ACCENTS[0], 26, Vector2(380, 74), true)
	play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play.pressed.connect(_start_match)
	box.add_child(play)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var change := _make_button("Change fighter", TAB_ACCENTS[1], 16, Vector2(180, 44))
	change.pressed.connect(_show_tab.bind(1))
	row.add_child(change)
	var practice := _make_button("Practice", TAB_ACCENTS[2], 16, Vector2(160, 44))
	practice.tooltip_text = "Training dummies, no opponent. Tab switches element (try elemental reactions)."
	practice.pressed.connect(_start_practice)
	row.add_child(practice)
	var quit := _make_button("Quit", Color(0.6, 0.62, 0.7), 16, Vector2(120, 44))
	quit.pressed.connect(func() -> void: get_tree().quit())
	row.add_child(quit)
	return box


func _build_character() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)

	# Left: the envoys grouped under their element (main envoy first), two per row.
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(column)
	column.add_child(_label("CHOOSE YOUR ENVOY", 15, DIM))
	for element: int in [CharacterLook.Element.WATER, CharacterLook.Element.EARTH, CharacterLook.Element.FIRE, CharacterLook.Element.AIR]:
		var accent: Color = ELEMENT_ACCENTS[element]
		var header := _label(str(ELEMENT_NAMES[element]).to_upper(), 12, accent)
		column.add_child(header)
		var cards := GridContainer.new()
		cards.columns = 2
		cards.add_theme_constant_override("h_separation", 8)
		cards.add_theme_constant_override("v_separation", 4)
		column.add_child(cards)
		for stats: FighterStats in _fighters:
			if stats.element != element:
				continue
			var kind: String = "MAIN" if stats.sub_element == "" else stats.sub_element.to_upper()
			var card := _make_button("%s  ·  %s" % [kind, stats.display_name.get_slice(" ", 0)], accent, 12, Vector2(172, 30))
			card.alignment = HORIZONTAL_ALIGNMENT_LEFT
			card.toggle_mode = true
			card.set_meta(&"stats", stats)
			card.pressed.connect(_select_fighter.bind(stats))
			cards.add_child(card)
			_cards.append(card)

	# Middle: the fighter in 3D.
	var view_box := SubViewportContainer.new()
	view_box.stretch = true
	view_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view_box.custom_minimum_size = Vector2(220, 360)
	row.add_child(view_box)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	view_box.add_child(viewport)
	_build_preview(viewport)

	# Right: name and stats.
	var info := VBoxContainer.new()
	info.custom_minimum_size.x = 270
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 8)
	row.add_child(info)
	_info_name = _label("", 28, TEXT)
	_info_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # Long names wrap instead of widening the page.
	info.add_child(_info_name)
	_info_title = _label("", 16, DIM)
	info.add_child(_info_title)
	_info_role = _label("", 15, TEXT)
	_info_role.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(_info_role)
	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	info.add_child(gap)
	info.add_child(_label("Health", 14, DIM))
	_info_health = _stat_bar(200.0)
	info.add_child(_info_health)
	info.add_child(_label("Speed", 14, DIM))
	_info_speed = _stat_bar(8.0)
	info.add_child(_info_speed)
	var gap2 := Control.new()
	gap2.custom_minimum_size.y = 10
	info.add_child(gap2)
	_info_moves = _label("", 14, TEXT)
	_info_moves.tab_stops = PackedFloat32Array([56.0])  # Lines up the move names after the keys.
	info.add_child(_info_moves)
	return row


func _build_preview(viewport: SubViewport) -> void:
	var camera := Camera3D.new()
	camera.fov = 38.0
	camera.transform = Transform3D.IDENTITY.looking_at(Vector3(0, -0.1, -3.4)).translated(Vector3(0, 1.05, 3.4))
	viewport.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	sun.light_energy = 1.1
	viewport.add_child(sun)
	_preview_light = OmniLight3D.new()  # Rim light in the element's colour.
	_preview_light.position = Vector3(-1.2, 1.8, -1.4)
	_preview_light.omni_range = 5.0
	_preview_light.light_energy = 3.0
	viewport.add_child(_preview_light)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.35, 0.37, 0.45)
	viewport.add_child(env)

	_preview_pivot = Node3D.new()
	viewport.add_child(_preview_pivot)
	var scene := load(PLAYER_MODEL) as PackedScene
	if scene == null:
		return
	_preview_model = scene.instantiate() as Node3D
	_preview_pivot.add_child(_preview_model)
	_preview_body = StandardMaterial3D.new()
	_preview_body.roughness = 0.55
	_preview_joints = StandardMaterial3D.new()
	_preview_joints.roughness = 0.4
	for mesh: MeshInstance3D in _preview_model.find_children("*", "MeshInstance3D", true, false):
		if mesh.name.ends_with("Surface"):
			mesh.material_override = _preview_body
		elif mesh.name.ends_with("Joints"):
			mesh.material_override = _preview_joints
	_pose_preview()


## Holds the fighter in a guard stance (a single frame of the Boxing clip).
func _pose_preview() -> void:
	var players: Array[Node] = _preview_model.find_children("*", "AnimationPlayer", true, false)
	var source_scene := load(GUARD_POSE[0]) as PackedScene
	if players.is_empty() or source_scene == null:
		return
	var source_root: Node = source_scene.instantiate()
	var source_players: Array[Node] = source_root.find_children("*", "AnimationPlayer", true, false)
	if source_players.is_empty():
		source_root.free()
		return
	var source: Animation = (source_players[0] as AnimationPlayer).get_animation("mixamo_com")
	source_root.free()
	var pose := Animation.new()
	pose.length = 1.0
	pose.loop_mode = Animation.LOOP_LINEAR
	for i in source.get_track_count():
		var type: int = source.track_get_type(i)
		var t: int = pose.add_track(type)
		pose.track_set_path(t, source.track_get_path(i))
		match type:
			Animation.TYPE_POSITION_3D:
				pose.position_track_insert_key(t, 0.0, source.position_track_interpolate(i, GUARD_POSE[1]))
			Animation.TYPE_ROTATION_3D:
				pose.rotation_track_insert_key(t, 0.0, source.rotation_track_interpolate(i, GUARD_POSE[1]))
			Animation.TYPE_SCALE_3D:
				pose.scale_track_insert_key(t, 0.0, source.scale_track_interpolate(i, GUARD_POSE[1]))
	var library := AnimationLibrary.new()
	library.add_animation("guard", pose)
	var player := players[0] as AnimationPlayer
	player.add_animation_library("menu", library)
	player.play("menu/guard")


func _build_controls() -> Control:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var columns := HBoxContainer.new()
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 48)
	scroll.add_child(columns)
	var halves: Array[VBoxContainer] = []
	for i in 2:
		var half := VBoxContainer.new()
		half.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		half.add_theme_constant_override("separation", 6)
		columns.add_child(half)
		halves.append(half)
	for g in CONTROLS.size():
		var group: Array = CONTROLS[g]
		var half: VBoxContainer = halves[0 if g < 2 else 1]
		var heading := _label(String(group[0]).to_upper(), 15, TAB_ACCENTS[2].lightened(0.2))
		if half.get_child_count() > 0:
			var gap := Control.new()
			gap.custom_minimum_size.y = 14
			half.add_child(gap)
		half.add_child(heading)
		for entry: Array in group[1]:
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 14)
			line.add_child(_key_chip(_key_text(entry[0])))
			var what := _label(entry[1], 16, TEXT)
			what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			line.add_child(what)
			half.add_child(line)
	return scroll


func _build_settings() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 26)
	box.custom_minimum_size.x = 520
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.alignment = BoxContainer.ALIGNMENT_CENTER

	# Volume.
	var volume_row := _setting_row(box, "Volume")
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = GameSettings.volume * 100.0
	slider.custom_minimum_size = Vector2(260, 24)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	volume_row.add_child(slider)
	_volume_label = _label("%d%%" % roundi(slider.value), 16, TEXT)
	_volume_label.custom_minimum_size.x = 56
	volume_row.add_child(_volume_label)
	slider.value_changed.connect(func(value: float) -> void:
		GameSettings.volume = value / 100.0
		_volume_label.text = "%d%%" % roundi(value)
		_apply_settings())

	# Fullscreen.
	var screen_row := _setting_row(box, "Fullscreen")
	var toggle := CheckButton.new()
	toggle.button_pressed = GameSettings.fullscreen
	toggle.toggled.connect(func(on: bool) -> void:
		GameSettings.fullscreen = on
		_apply_settings())
	screen_row.add_child(toggle)

	# Graphics quality.
	var quality_row := _setting_row(box, "Graphics quality")
	var quality := OptionButton.new()
	for option: String in ["Low", "Medium", "High"]:
		quality.add_item(option)
	quality.selected = GameSettings.quality
	quality.custom_minimum_size = Vector2(180, 40)
	quality.add_theme_font_size_override("font_size", 16)
	quality.item_selected.connect(func(index: int) -> void:
		GameSettings.quality = index as GameSettings.Quality
		_apply_settings())
	quality_row.add_child(quality)

	box.add_child(_label("Low runs smoother on slower computers; High looks sharpest.", 13, DIM))
	return box


func _setting_row(parent: Control, title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	var name_label := _label(title, 18, TEXT)
	name_label.custom_minimum_size.x = 200
	row.add_child(name_label)
	parent.add_child(row)
	return row


# ---------------------------------------------------------------- behaviour

## Shows section `index`, fading the old one out and the new one in.
func _show_tab(index: int, animate: bool = true) -> void:
	if index == _current_tab or _busy:
		return
	var old: Control = _sections[_current_tab] if _current_tab >= 0 else null
	_current_tab = index
	for i in _tab_buttons.size():
		_tab_buttons[i].button_pressed = i == index
	var accent: Color = TAB_ACCENTS[index]
	var target_border: Color = accent * Color(1, 1, 1, 0.35)
	if not animate or old == null:
		if old:
			old.visible = false
		_sections[index].visible = true
		_sections[index].modulate.a = 1.0
		_content_style.border_color = target_border
		return
	_busy = true
	var tween := create_tween()
	tween.tween_property(old, "modulate:a", 0.0, 0.14)
	tween.parallel().tween_property(_content_style, "border_color", target_border, 0.3)
	tween.tween_callback(func() -> void:
		old.visible = false
		var section: Control = _sections[index]
		section.modulate.a = 0.0
		section.visible = true
		_busy = false)
	tween.tween_property(_sections[index], "modulate:a", 1.0, 0.22)


func _select_fighter(stats: FighterStats) -> void:
	if stats == null:
		return
	GameSettings.selected_fighter = stats
	GameSettings.save_settings()
	var accent: Color = ELEMENT_ACCENTS[stats.element]
	for card: Button in _cards:
		card.button_pressed = card.get_meta(&"stats") == stats
	_info_name.text = stats.display_name
	_info_name.add_theme_color_override("font_color", accent)
	_info_title.text = stats.title
	_info_role.text = "%s  ·  %s" % [GameSettings.element_text(stats), stats.role]
	var numbers: Resource = _balance().for_element(stats.element) if _balance() and not stats.own_body_numbers else null
	_info_health.value = numbers.max_health if numbers else stats.max_health
	_info_speed.value = numbers.move_speed if numbers else stats.move_speed
	_info_moves.text = _move_list(stats)
	for bar: ProgressBar in [_info_health, _info_speed]:
		(bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = accent
	_play_fighter.text = stats.display_name.to_upper()
	_play_fighter.add_theme_color_override("font_color", accent)
	_play_element.text = "%s  ·  %s  ·  %s" % [GameSettings.element_text(stats), stats.title, stats.role]
	var colors: Array = GameSettings.outfit(stats)
	if _preview_body:
		_preview_body.albedo_color = colors[0]
		_preview_joints.albedo_color = colors[1]
		_preview_light.light_color = accent
		_preview_pivot.scale = Vector3.ONE * stats.body_scale
		# A little hop so the swap is noticeable.
		_preview_model.position.y = 0.0
		var hop := create_tween()
		hop.tween_property(_preview_model, "position:y", 0.12, 0.12).set_ease(Tween.EASE_OUT)
		hop.tween_property(_preview_model, "position:y", 0.0, 0.18).set_ease(Tween.EASE_IN)
	(_background.material as ShaderMaterial).set_shader_parameter("accent", accent)


func _balance() -> Balance:
	return load(Player.BALANCE_PATH) as Balance


## "K  Fire Whip" etc. for the fighter's abilities.
func _move_list(stats: FighterStats) -> String:
	if stats.moves_scene == null:
		return ""
	var kit: Node = stats.moves_scene.instantiate()
	var lines: PackedStringArray = []
	for slot: Move.Slot in [Move.Slot.BASIC, Move.Slot.SKILL_1, Move.Slot.SKILL_2, Move.Slot.SKILL_4, Move.Slot.SKILL_5, Move.Slot.SKILL_3, Move.Slot.MOVEMENT, Move.Slot.ULTIMATE]:
		for child: Node in kit.get_children():
			if child is Move and (child as Move).slot == slot:
				lines.append("%s\t%s" % [Move.KEY_NAMES[slot], (child as Move).move_name])
	kit.free()
	return "\n".join(lines)


func _apply_settings() -> void:
	GameSettings.apply(get_viewport())
	GameSettings.save_settings()


func _start_practice() -> void:
	GameSettings.practice = true
	_go_to_arena()


func _start_match() -> void:
	GameSettings.practice = false
	_go_to_arena()


func _go_to_arena() -> void:
	if _leaving:
		return
	_leaving = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", 1.0, 0.45)
	tween.tween_callback(func() -> void: get_tree().change_scene_to_file(ARENA_SCENE))


# ---------------------------------------------------------------- pieces

func _label(text: String, size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


## A tab: plain text with a coloured underline that shows on hover / when chosen.
func _make_tab_button(text: String, accent: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(130, 46)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", DIM)
	button.add_theme_color_override("font_hover_color", TEXT)
	button.add_theme_color_override("font_pressed_color", accent)
	button.add_theme_color_override("font_hover_pressed_color", accent.lightened(0.2))
	var normal := _flat(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0)
	var hover := _flat(Color(1, 1, 1, 0.04), accent * Color(1, 1, 1, 0.5), 0)
	var chosen := _flat(accent * Color(1, 1, 1, 0.1), accent, 0)
	for style: StyleBoxFlat in [hover, chosen]:
		style.border_width_bottom = 3
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", chosen)
	button.add_theme_stylebox_override("hover_pressed", chosen)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_add_hover_motion(button, 1.04)
	return button


## A rounded button outlined in `accent` that glows when hovered.
func _make_button(text: String, accent: Color, font_size: int, min_size: Vector2, filled: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = min_size
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color.WHITE if filled else TEXT)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	var base: Color = accent * Color(1, 1, 1, 0.85 if filled else 0.08)
	var normal := _flat(base, accent * Color(1, 1, 1, 0.6), 10)
	var hover := _flat(accent * Color(1, 1, 1, 1.0 if filled else 0.22), accent, 10)
	hover.shadow_color = accent * Color(1, 1, 1, 0.45)
	hover.shadow_size = 14
	var pressed := _flat(accent * Color(1, 1, 1, 0.35), accent.lightened(0.3), 10)
	pressed.border_width_left = 5
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("hover_pressed", pressed)
	var focus := _flat(Color(0, 0, 0, 0), accent.lightened(0.4), 10)
	focus.draw_center = false
	button.add_theme_stylebox_override("focus", focus)
	_add_hover_motion(button, 1.03)
	return button


func _flat(fill: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1 if radius > 0 else 0)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(10)
	style.content_margin_left = 18
	style.content_margin_right = 18
	return style


## Grows the control a little while the mouse is over it.
func _add_hover_motion(control: Control, grow: float) -> void:
	control.resized.connect(func() -> void: control.pivot_offset = control.size / 2.0)
	control.mouse_entered.connect(func() -> void:
		create_tween().tween_property(control, "scale", Vector2.ONE * grow, 0.12).set_trans(Tween.TRANS_SINE))
	control.mouse_exited.connect(func() -> void:
		create_tween().tween_property(control, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_SINE))


func _stat_bar(max_value: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.max_value = max_value
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(240, 10)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(1, 1, 1, 0.08)
	back.set_corner_radius_all(5)
	var fill := StyleBoxFlat.new()
	fill.bg_color = TEXT
	fill.set_corner_radius_all(5)
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", fill)
	return bar


## A rounded "key cap" showing a key or mouse button.
func _key_chip(text: String) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.custom_minimum_size = Vector2(130, 34)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.06)
	style.border_color = Color(1, 1, 1, 0.18)
	style.set_border_width_all(1)
	style.border_width_bottom = 3
	style.set_corner_radius_all(6)
	style.set_content_margin_all(4)
	chip.add_theme_stylebox_override("panel", style)
	chip.add_child(_label(text, 15, TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	return chip


## The keys/buttons bound to an action, e.g. "W" or "Left Mouse".
func _key_text(action: StringName) -> String:
	if not InputMap.has_action(action):
		return "—"
	var names: PackedStringArray = []
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key := event as InputEventKey
			var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
			names.append(OS.get_keycode_string(code))
		elif event is InputEventMouseButton:
			match (event as InputEventMouseButton).button_index:
				MOUSE_BUTTON_LEFT: names.append("Left Mouse")
				MOUSE_BUTTON_RIGHT: names.append("Right Mouse")
				MOUSE_BUTTON_MIDDLE: names.append("Middle Mouse")
				_: names.append("Mouse %d" % (event as InputEventMouseButton).button_index)
	return " / ".join(names) if not names.is_empty() else "—"
