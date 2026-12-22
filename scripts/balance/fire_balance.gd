class_name FireBalance
extends Resource
## Fire: aggressive, high damage. (Lives inside data/balance.tres.)

@export_group("Body")
@export var max_health: float = 110.0
@export var move_speed: float = 6.4

@export_group("Combo (J / Left mouse)")
## Damage of the first, middle and last hit. Each hit fires a small fire blast.
@export var combo_damage: Array[float] = [10.0, 10.0, 16.0]
@export var combo_knockback: Array[float] = [1.0, 1.0, 4.0]
@export var combo_speed: float = 1.0
@export var blast_speed: float = 28.0
@export var blast_range: float = 9.0

@export_group("Fire Whip (K)")
@export var whip_damage: float = 26.0
@export var whip_range: float = 5.5
## Width of the sweep in degrees.
@export var whip_angle: float = 150.0
@export var whip_knockback: float = 5.0
@export var whip_cooldown: float = 4.0

@export_group("Big Fireball (L)")
@export var fireball_charge_time: float = 0.6
@export var fireball_damage: float = 34.0
@export var fireball_radius: float = 3.5
@export var fireball_speed: float = 22.0
@export var fireball_cooldown: float = 7.0

@export_group("Fire Burst (Q)")
@export var burst_damage: float = 12.0
@export var burst_radius: float = 4.0
@export var burst_knockback: float = 11.0
@export var burst_cooldown: float = 8.0

@export_group("Jet Dash (Shift)")
@export var jet_distance: float = 8.0
@export var jet_time: float = 0.3
## Seconds of hovering after the dash.
@export var jet_hover_time: float = 1.2
@export var jet_cooldown: float = 4.0

@export_group("Lightning Strike (R)")
@export var lightning_charge_time: float = 1.0
@export var lightning_damage: float = 75.0
@export var lightning_radius: float = 2.5
## How far away it can strike an enemy.
@export var lightning_range: float = 25.0
@export var lightning_stun: float = 0.6


@export_group("Fire Stream (C)")
## A roaring stream of flame from your hands, like a flamethrower.
@export var stream_time: float = 1.2
@export var stream_range: float = 6.0
@export var stream_damage_per_tick: float = 4.0
@export var stream_tick: float = 0.15
@export var stream_cooldown: float = 7.0

@export_group("Flame Wheel (V)")
## A wheel of fire that rolls along the ground, burning everything it passes.
@export var wheel_damage: float = 22.0
@export var wheel_speed: float = 13.0
@export var wheel_range: float = 16.0
@export var wheel_cooldown: float = 8.0
