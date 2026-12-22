class_name CombatTuning
extends Resource
## The one place to tune shared combat numbers: cooldowns, ultimate energy,
## element matchups, hit feel (hit-stop, afterimages), dodge and perfect dodge,
## and the directional attacks (lunge, launcher, aerial chain, dive kick).
## Edit data/combat_tuning.tres in the Inspector (values not saved in the file
## use the defaults written here).

@export_group("Cooldowns (seconds)")
@export var daichi: FighterCooldowns
@export var mizuki: FighterCooldowns
@export var homura: FighterCooldowns
@export var hayate: FighterCooldowns

@export_group("Ultimate energy")
## Multiplies the energy gained from dealing and taking damage (1.5 = 50% faster).
@export var energy_gain_multiplier: float = 1.5

@export_group("Envoys")
## Each sub-element envoy's numbers (its FighterStats' Tuning Id picks one).
@export var shizuku: EnvoyTuning

@export_group("Element matchups")
## Water beats Fire, Fire beats Air, Air beats Earth, Earth beats Water.
## Extra damage the winning element deals to the losing one (0.15 = +15%).
@export var advantage_damage_bonus: float = 0.15
## Damage the winning element takes from the losing one is cut by this (0.1 = -10%).
@export var advantage_damage_reduction: float = 0.10

@export_group("Hit feel")
## Hit-stop: the game freezes for a moment when a melee blow lands (real seconds).
@export var hit_stop_light: float = 0.05
@export var hit_stop_heavy: float = 0.10
## Game speed during hit-stop (0.05 = almost frozen).
@export var hit_stop_time_scale: float = 0.05
## Camera shake when a melee blow lands (light / heavy).
@export var hit_shake_light: float = 0.03
@export var hit_shake_heavy: float = 0.08
## Afterimages left behind by dodges, lunges and dive kicks.
@export var afterimage_interval: float = 0.045
@export var afterimage_life: float = 0.3
@export var afterimage_alpha: float = 0.45
## A skill, heavy, dodge or jump can cancel a combo hit once its blow has landed.
@export var cancels_enabled: bool = true

@export_group("Dodge")
## Ctrl + a direction, or double-tap a direction key.
@export var dodge_distance: float = 5.0
@export var dodge_time: float = 0.25
## Invulnerable for this long from the start of the dodge.
@export var dodge_iframes: float = 0.2
## Dodges in a row before waiting; each charge comes back after dodge_recharge.
@export var dodge_charges: int = 2
@export var dodge_recharge: float = 1.5
## Dodges allowed per jump.
@export var air_dodges: int = 1
## Two taps of the same direction key within this many seconds = dodge.
@export var double_tap_window: float = 0.25

@export_group("Perfect dodge")
## Dodging an attack this soon after the dodge starts is a perfect dodge.
@export var perfect_window: float = 0.15
## Slow motion afterwards: game speed and how long (real seconds).
@export var perfect_slow_scale: float = 0.35
@export var perfect_slow_time: float = 0.5
## Damage bonus for a counter-attack after a perfect dodge, and for how long.
@export var perfect_counter_bonus: float = 0.5
@export var perfect_counter_time: float = 1.5

@export_group("Element dodge styles")
## Earth (Stone Step): shorter dodge, then takes less damage for a moment.
@export var earth_dodge_distance: float = 0.8
@export var earth_dodge_armor: float = 0.7
@export var earth_dodge_armor_time: float = 0.6
## Water (Tide Slip): slides further.
@export var water_dodge_distance: float = 1.25
## Fire (Flame Step): much quicker, and burns enemies where it starts.
@export var fire_dodge_time: float = 0.6
@export var fire_dodge_damage: float = 5.0
@export var fire_dodge_radius: float = 1.6
## Air (Wind Step): longer invulnerability and one extra air dodge.
@export var air_dodge_iframe_bonus: float = 0.08
@export var air_dodge_extra_air_uses: int = 1

@export_group("Forward lunge (forward + attack)")
## Holding forward and attacking an enemy this far away dashes to them and strikes.
@export var lunge_min_range: float = 2.2
@export var lunge_max_range: float = 6.0
@export var lunge_speed: float = 18.0
@export var lunge_damage: float = 12.0
@export var lunge_knockback: float = 4.0

@export_group("Back launcher (back + attack)")
@export var launcher_damage: float = 14.0
## Upward speed given to the enemy (m/s).
@export var launcher_lift: float = 8.5
@export var launcher_reach: float = 1.4
## Jumping right after a launcher that landed jumps this high to follow (m/s).
@export var launcher_follow_jump: float = 8.5

@export_group("Aerial chain (attack in the air)")
@export var aerial_hits: int = 3
@export var aerial_damage: float = 8.0
@export var aerial_hit_time: float = 0.3
## Upward speed that keeps you and the enemy in the air during the chain.
@export var aerial_hover: float = 3.0
@export var aerial_juggle_lift: float = 3.2
@export var aerial_reach: float = 1.5

@export_group("Dive kick (after the aerial chain, or back + attack in the air)")
@export var dive_speed: float = 20.0
## Angle below horizontal (degrees).
@export var dive_angle: float = 50.0
@export var dive_damage: float = 16.0
@export var dive_radius: float = 2.2
@export var dive_knockback: float = 7.0


## The cooldown table for a fighter (one fighter per element).
func cooldowns_for(stats: FighterStats) -> FighterCooldowns:
	match stats.element:
		CharacterLook.Element.EARTH:
			return daichi
		CharacterLook.Element.WATER:
			return mizuki
		CharacterLook.Element.FIRE:
			return homura
		CharacterLook.Element.AIR:
			return hayate
	return null


## An envoy's numbers by its id (e.g. &"shizuku"), or null.
func envoy(id: StringName) -> EnvoyTuning:
	if id == &"" or not (id in self):
		return null
	return get(id) as EnvoyTuning


## The shared tuning file (loaded once).
static func shared() -> CombatTuning:
	if _shared == null:
		_shared = load("res://data/combat_tuning.tres") as CombatTuning
	return _shared


static var _shared: CombatTuning = null


## Element matchup: 1.15 when the attacker's element beats the target's, 0.9
## when the target's element beats the attacker's, else 1.
func matchup_factor(attacker_element: int, target_element: int) -> float:
	if attacker_element < 0 or target_element < 0:
		return 1.0
	if BEATS.get(attacker_element, -1) == target_element:
		return 1.0 + advantage_damage_bonus
	if BEATS.get(target_element, -1) == attacker_element:
		return 1.0 - advantage_damage_reduction
	return 1.0


## Water > Fire > Air > Earth > Water.
const BEATS: Dictionary = {
	CharacterLook.Element.WATER: CharacterLook.Element.FIRE,
	CharacterLook.Element.FIRE: CharacterLook.Element.AIR,
	CharacterLook.Element.AIR: CharacterLook.Element.EARTH,
	CharacterLook.Element.EARTH: CharacterLook.Element.WATER,
}
