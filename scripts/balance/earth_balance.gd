class_name EarthBalance
extends Resource
## Earth: heavy, slow, tanky. (Lives inside data/balance.tres.)

@export_group("Body")
@export var max_health: float = 170.0
@export var move_speed: float = 5.2

@export_group("Combo (J / Left mouse)")
## Damage of the first, middle and last hit. Each punch throws a stone chunk.
@export var combo_damage: Array[float] = [10.0, 10.0, 17.0]
@export var combo_knockback: Array[float] = [1.5, 1.5, 7.0]
@export var combo_speed: float = 0.9
@export var rock_speed: float = 22.0
@export var rock_range: float = 8.0

@export_group("Earth Column (K)")
@export var column_damage: float = 24.0
## How far away it can raise a column under an enemy.
@export var column_range: float = 12.0
## Warning time before the column bursts up.
@export var column_delay: float = 0.35
@export var column_radius: float = 1.4
## Upward launch speed.
@export var column_launch: float = 10.0
@export var column_cooldown: float = 6.0

@export_group("Boulder Throw (L)")
@export var boulder_lift_time: float = 0.55
@export var boulder_damage: float = 34.0
@export var boulder_radius: float = 2.2
@export var boulder_speed: float = 20.0
@export var boulder_cooldown: float = 8.0

@export_group("Earth Wall (Q)")
## Damage the wall can take before it breaks.
@export var wall_health: float = 120.0
@export var wall_time: float = 8.0
@export var wall_width: float = 4.0
@export var wall_height: float = 3.0
@export var wall_cooldown: float = 10.0

@export_group("Earth Surf (hold Shift)")
## Riding speed (metres a second).
@export var surf_speed: float = 10.0
## Longest ride, if you keep holding Shift.
@export var surf_max_time: float = 2.2
## How fast the rock ridge lifts you (metres a second) ...
@export var surf_rise_speed: float = 1.6
## ... up to this high above where you started.
@export var surf_max_height: float = 3.0
## How long the rock ridge stays before it sinks back.
@export var surf_track_life: float = 5.0
## Damage to anyone run over.
@export var surf_damage: float = 8.0
@export var surf_cooldown: float = 5.0

@export_group("Earthquake (R)")
@export var quake_damage: float = 40.0
@export var quake_radius: float = 14.0
## Everyone standing on the ground is stunned this long.
@export var quake_stun: float = 2.0


@export_group("Rock Barrage (C)")
## Rough rocks rip out of the ground around you and fly at the enemy one by one.
@export var barrage_count: int = 5
@export var barrage_damage: float = 9.0
@export var barrage_speed: float = 26.0
@export var barrage_range: float = 14.0
@export var barrage_cooldown: float = 7.0

@export_group("Earth Grip (V)")
## Stone jaws burst up and clamp the enemy's legs, holding them in place.
@export var grip_damage: float = 14.0
@export var grip_range: float = 11.0
@export var grip_stun: float = 1.3
@export var grip_cooldown: float = 9.0
