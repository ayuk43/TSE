class_name WaterBalance
extends Resource
## Water: control, slowing, freezing and some healing. (Lives inside data/balance.tres.)

@export_group("Body")
@export var max_health: float = 130.0
@export var move_speed: float = 6.0

@export_group("Combo (J / Left mouse)")
## Damage of the first, middle and last hit (water whips).
@export var combo_damage: Array[float] = [10.0, 10.0, 16.0]
@export var combo_knockback: Array[float] = [0.6, 0.6, 2.5]
@export var combo_speed: float = 1.0
## How far the whips reach.
@export var whip_reach: float = 3.6
## The last hit soaks the target: this slow for this long.
@export var soaked_factor: float = 0.8
@export var soaked_time: float = 3.0

@export_group("Ice Spikes (K)")
@export var spike_damage: float = 10.0
@export var spike_count: int = 3
## Degrees between spikes.
@export var spike_spread: float = 10.0
@export var spike_speed: float = 30.0
@export var spike_range: float = 16.0
## Each spike slows: this speed factor for this long.
@export var spike_slow_factor: float = 0.7
@export var spike_slow_time: float = 1.5
@export var spike_cooldown: float = 4.0

@export_group("Freezing Wave (L)")
@export var wave_damage: float = 12.0
@export var wave_freeze_time: float = 1.5
@export var wave_speed: float = 14.0
@export var wave_range: float = 12.0
@export var wave_width: float = 3.0
@export var wave_cooldown: float = 9.0

@export_group("Water Shield (Q)")
@export var shield_time: float = 3.0
@export var shield_radius: float = 1.8
## Melee damage taken while the shield is up (projectiles are blocked fully).
@export var shield_melee_factor: float = 0.5
@export var shield_cooldown: float = 9.0

@export_group("Ice Slide (hold Shift)")
## Gliding speed (metres a second).
@export var slide_speed: float = 12.0
## Longest ride, if you keep holding Shift.
@export var slide_max_time: float = 2.5
## How fast the ice track climbs (metres a second) ...
@export var slide_rise_speed: float = 2.2
## ... up to this high above where you started.
@export var slide_max_height: float = 4.0
## How long the ice track stays before it melts.
@export var slide_track_life: float = 4.0
@export var slide_cooldown: float = 3.5

@export_group("Octopus Form (R)")
@export var octopus_time: float = 5.0
@export var octopus_radius: float = 5.0
@export var octopus_damage_per_hit: float = 6.0
@export var octopus_hit_interval: float = 0.5
@export var octopus_heal_per_second: float = 3.0
## Walking speed while in octopus form (fraction of normal).
@export var octopus_move_factor: float = 0.6


@export_group("Geyser (C)")
## Water erupts out of the ground under the enemy and throws them up.
@export var geyser_damage: float = 20.0
@export var geyser_range: float = 12.0
@export var geyser_delay: float = 0.45
@export var geyser_launch: float = 11.0
@export var geyser_cooldown: float = 7.0

@export_group("Healing Water (V)")
## Glowing water wraps around you and heals you over a few seconds.
@export var heal_amount: float = 30.0
@export var heal_time: float = 2.5
@export var heal_cooldown: float = 14.0
