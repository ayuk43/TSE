class_name AirBalance
extends Resource
## Air: fast and evasive, shortest cooldowns. (Lives inside data/balance.tres.)

@export_group("Body")
@export var max_health: float = 95.0
@export var move_speed: float = 7.5

@export_group("Combo (J / Left mouse)")
## Damage of the first, middle and last hit (fast air blasts).
@export var combo_damage: Array[float] = [10.0, 10.0, 16.0]
@export var combo_knockback: Array[float] = [3.0, 3.0, 6.0]
@export var combo_speed: float = 1.4
@export var blast_speed: float = 40.0
@export var blast_range: float = 10.0

@export_group("Air Slice (K)")
@export var slice_damage: float = 16.0
@export var slice_speed: float = 45.0
@export var slice_range: float = 20.0
@export var slice_cooldown: float = 2.5

@export_group("Tornado (L)")
@export var tornado_damage: float = 10.0
## Extra damage when the tornado throws the enemy.
@export var tornado_throw_damage: float = 10.0
@export var tornado_speed: float = 7.0
@export var tornado_time: float = 2.5
## Upward speed when lifted, how long they are held, and how hard they are thrown.
@export var tornado_lift: float = 8.0
@export var tornado_hold_time: float = 0.8
@export var tornado_throw: float = 12.0
@export var tornado_cooldown: float = 6.0

@export_group("Air Vortex (Q)")
@export var vortex_time: float = 2.0
@export var vortex_radius: float = 2.2
@export var vortex_cooldown: float = 6.0

@export_group("Double Jump + Glide (Shift)")
@export var air_jump_speed: float = 7.0
@export var air_jump_forward: float = 4.0
@export var glide_time: float = 1.5
@export var glide_cooldown: float = 2.5

@export_group("Air Sphere (R)")
@export var sphere_damage: float = 30.0
@export var sphere_radius: float = 10.0
@export var sphere_push: float = 18.0
@export var sphere_lift: float = 5.0


@export_group("Vacuum Pull (C)")
## Sucks the air in: enemies in front are dragged to you.
@export var pull_range: float = 9.0
@export var pull_damage: float = 6.0
@export var pull_cooldown: float = 7.0

@export_group("Tailwind (V)")
## The wind at your back: you run much faster for a few seconds.
@export var tailwind_time: float = 4.0
@export var tailwind_speed: float = 1.45
@export var tailwind_cooldown: float = 12.0
