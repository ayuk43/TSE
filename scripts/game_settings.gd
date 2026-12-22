class_name GameSettings
extends RefCounted
## Settings and choices that last between scenes (menu -> arena): the chosen
## fighter, volume, fullscreen and graphics quality. Volume / fullscreen /
## quality are saved to user://settings.cfg so they're remembered next time.
## Everything here is static: use it as GameSettings.volume etc. from anywhere.

enum Quality { LOW, MEDIUM, HIGH }

const SAVE_PATH: String = "user://settings.cfg"

## Every fighter, in the order the menu shows them: the four main envoys, then
## the ten sub-element envoys.
const FIGHTERS: Array[String] = [
	"res://characters/mizuki/mizuki.tres",  # Water
	"res://characters/daichi/daichi.tres",        # Earth
	"res://characters/homura/homura.tres",           # Fire
	"res://characters/hayate/hayate.tres",          # Air
	"res://characters/shizuku/shizuku.tres",      # Water (Healing)
	"res://characters/vesper/vesper.tres",    # Water (Blood control)
	"res://characters/thorne/thorne.tres",    # Water (Plant control)
	"res://characters/kova/kova.tres",        # Earth (Metal)
	"res://characters/oruk/oruk.tres",        # Earth (Lava)
	"res://characters/zahid/zahid.tres",      # Earth (Sand)
	"res://characters/zarek/zarek.tres",      # Fire (Lightning)
	"res://characters/dax/dax.tres",          # Fire (Combustion)
	"res://characters/soren/soren.tres",      # Air (True flight)
	"res://characters/lumi/lumi.tres",        # Air (Spirit projection)
]


## "Fire" or, for a sub-element envoy, "Fire · Lightning".
static func element_text(stats: FighterStats) -> String:
	var main: String = str(CharacterLook.Element.keys()[stats.element]).capitalize()
	return main if stats.sub_element == "" else "%s · %s" % [main, stats.sub_element]


## Shirt and shorts colours for a fighter (its own, else its element's).
static func outfit(stats: FighterStats) -> Array:
	return stats.outfit_colors if stats.outfit_colors.size() >= 2 else CharacterLook.ELEMENT_COLORS[stats.element]

## Buttons added in code if the Input Map doesn't have them yet
## (action: physical key). They also appear in Project Settings > Input Map.
const EXTRA_KEYS: Dictionary = {
	&"combo_kicks": KEY_Z,
	&"combo_brawler": KEY_X,
	&"skill_4": KEY_C,
	&"skill_5": KEY_V,
}

## The fighter picked in the menu (null = the arena's own default).
static var selected_fighter: FighterStats = null
## True = the arena opens in Practice (dummies, Tab switches fighter, no opponent).
static var practice: bool = false
static var volume: float = 0.8  ## 0..1
static var fullscreen: bool = false
static var quality: Quality = Quality.HIGH
static var _loaded: bool = false


## Reads the saved settings once (later calls do nothing).
static func load_settings() -> void:
	if _loaded:
		return
	_loaded = true
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) != OK:
		return
	volume = clampf(file.get_value("audio", "volume", volume), 0.0, 1.0)
	fullscreen = file.get_value("display", "fullscreen", fullscreen)
	quality = clampi(file.get_value("display", "quality", quality), Quality.LOW, Quality.HIGH) as Quality
	var fighter_path: String = file.get_value("game", "fighter", "")
	if fighter_path != "" and ResourceLoader.exists(fighter_path):
		selected_fighter = load(fighter_path) as FighterStats


static func save_settings() -> void:
	var file := ConfigFile.new()
	file.set_value("audio", "volume", volume)
	file.set_value("display", "fullscreen", fullscreen)
	file.set_value("display", "quality", quality)
	file.set_value("game", "fighter", selected_fighter.resource_path if selected_fighter else "")
	file.save(SAVE_PATH)


## Applies volume, fullscreen and graphics quality to the running game.
static func apply(viewport: Viewport) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(0, volume <= 0.001)
	var mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
	if viewport == null:
		return
	match quality:
		Quality.LOW:
			viewport.scaling_3d_scale = 0.7
			viewport.msaa_3d = Viewport.MSAA_DISABLED
			viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			RenderingServer.directional_shadow_atlas_set_size(1024, false)
		Quality.MEDIUM:
			viewport.scaling_3d_scale = 0.85
			viewport.msaa_3d = Viewport.MSAA_DISABLED
			viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
		Quality.HIGH:
			viewport.scaling_3d_scale = 1.0
			viewport.msaa_3d = Viewport.MSAA_4X
			viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			RenderingServer.directional_shadow_atlas_set_size(4096, true)


## Makes sure the combo buttons exist even if the Input Map lost them.
static func ensure_input_actions() -> void:
	for action: StringName in EXTRA_KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		var key := InputEventKey.new()
		key.physical_keycode = EXTRA_KEYS[action]
		InputMap.action_add_event(action, key)
