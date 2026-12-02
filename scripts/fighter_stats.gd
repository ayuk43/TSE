class_name FighterStats
extends Resource
## One fighter's tunable numbers. Each fighter has a file in data/fighters/
## (for example ryn.tres). Double-click it in the FileSystem panel to edit the
## values in the Inspector; the Player reads them when the game starts.
## Move-specific numbers (skills, ultimate) are added here as each move is built.

@export var display_name: String = "Fighter"
@export var title: String = ""
@export var element: CharacterLook.Element = CharacterLook.Element.FIRE
@export var role: String = ""

@export_group("Body")
@export var max_health: float = 100.0
@export var move_speed: float = 6.0  ## Metres per second.

@export_group("Basic combo (left click)")
## Damage of hit 1, hit 2 and the finisher.
@export var combo_damage: Array[float] = [10.0, 10.0, 18.0]
## Push on the target for each hit (m/s).
@export var combo_knockback: Array[float] = [1.0, 1.0, 6.0]
## How far in front of you the hit area sits (metres).
@export var combo_reach: float = 1.1
## Size of the hit area (metres).
@export var combo_radius: float = 0.9

@export_group("Energy")
## Energy gained per point of damage you deal (0.5 = 1 energy per 2 damage).
@export var energy_per_damage_dealt: float = 0.5
## Energy gained per point of damage you take (0.25 = 1 energy per 4 damage).
@export var energy_per_damage_taken: float = 0.25
