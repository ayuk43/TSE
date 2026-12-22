class_name FighterStats
extends Resource
## One fighter's tunable numbers. Each fighter has a file in data/fighters/
## (for example homura.tres). Double-click it in the FileSystem panel to edit the
## values in the Inspector; the Player reads them when the game starts.
## Move numbers (damage, cooldowns...) live on the move nodes in moves_scene.

@export var display_name: String = "Fighter"
@export var title: String = ""
@export var element: CharacterLook.Element = CharacterLook.Element.FIRE
@export var role: String = ""
## Sub-element envoys only (e.g. "Lightning"); empty for the four main envoys.
@export var sub_element: String = ""
## Shirt and shorts colours. Empty = the element's colours.
@export var outfit_colors: Array[Color] = []
## On: health and speed come from this file. Off: from data/balance.tres
## (the four main envoys).
@export var own_body_numbers: bool = false
## Sub-element envoys: which entry of data/combat_tuning.tres (Envoys) holds
## this fighter's numbers (health, speed, combo, every move). Empty = none.
@export var tuning_id: StringName = &""

## How the computer plays this fighter. AUTO = by element.
enum AiStyle { AUTO, CLOSE, MID, RANGED }
@export var ai_style: AiStyle = AiStyle.AUTO

@export_group("Body")
@export var max_health: float = 100.0
@export var move_speed: float = 6.0  ## Metres per second.
## Visual size of the model (1 = normal). Collision stays the same size.
@export var body_scale: float = 1.0

@export_group("Moves")
## The scene holding this fighter's eight moves (see scenes/fighters/).
## Each move's numbers are tuned on its node in that scene.
@export var moves_scene: PackedScene

@export_group("Energy")
## Energy gained per point of damage you deal (0.5 = 1 energy per 2 damage).
@export var energy_per_damage_dealt: float = 0.5
## Energy gained per point of damage you take (0.25 = 1 energy per 4 damage).
@export var energy_per_damage_taken: float = 0.25
