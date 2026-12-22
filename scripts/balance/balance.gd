class_name Balance
extends Resource
## THE place to tune the four elements: every damage, speed, cooldown and
## duration number. Select data/balance.tres in the FileSystem dock, then open
## Fire / Water / Earth / Air in the Inspector. Times are in seconds, distances
## in metres, speeds in metres per second.
##
## Balance idea: Fire and Earth hit hardest, Air is fastest with the shortest
## cooldowns, Water has the most control and some healing.

@export var fire: FireBalance
@export var water: WaterBalance
@export var earth: EarthBalance
@export var air: AirBalance

@export_group("Ultimate energy")
## Energy needed for the ultimate (R).
@export var ultimate_energy: float = 100.0
## Multiplies the energy gained from dealing and taking damage.
@export var energy_gain_multiplier: float = 1.5

@export_group("Elemental reactions")
## Two different elements hitting the same target within this many seconds
## cause a reaction (Steam Burst, Mudlock, Magma, Firestorm, Sandstorm, Tempest).
@export var reaction_window: float = 2.0
## Steam Burst (Water + Fire): explosion that blinds (screen fogs).
@export var steam_damage: float = 12.0
@export var steam_radius: float = 3.0
@export var steam_blind: float = 1.5
## Mudlock (Earth + Water): stuck in mud.
@export var mud_damage: float = 8.0
@export var mud_root: float = 1.5
## Magma (Earth + Fire): a lava pool that burns.
@export var magma_damage_per_tick: float = 5.0
@export var magma_radius: float = 2.2
@export var magma_time: float = 3.0
## Firestorm (Fire + Air): Burn spreads to everyone nearby.
@export var firestorm_damage: float = 8.0
@export var firestorm_radius: float = 5.0
@export var firestorm_burn_stacks: int = 2
## Sandstorm (Earth + Air): no skills for a moment.
@export var sand_damage: float = 6.0
@export var sand_radius: float = 4.0
@export var sand_silence: float = 1.0
## Tempest (Water + Air): a lightning strike that stuns.
@export var tempest_damage: float = 15.0
@export var tempest_stun: float = 0.75


## The numbers for one element (CharacterLook.Element).
func for_element(element: int) -> Resource:
	match element:
		CharacterLook.Element.FIRE:
			return fire
		CharacterLook.Element.WATER:
			return water
		CharacterLook.Element.EARTH:
			return earth
		CharacterLook.Element.AIR:
			return air
	return null
