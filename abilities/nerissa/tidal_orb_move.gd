extends Move
## Nerissa's Skill 1 (Q): a water orb, 20 damage, that bounces off walls and
## blocks up to 3 times before bursting.

@export var projectile_scene: PackedScene
@export var damage: float = 20.0
@export var speed: float = 16.0
@export var bounces: int = 3


func _perform() -> void:
	var aim: Vector3 = fighter.aim_direction()
	fighter.face(aim)
	fighter.start_action(0.3, &"cast", 0.6)
	var orb := projectile_scene.instantiate() as TidalOrb
	orb.direction = aim
	orb.attacker = fighter
	orb.damage = scaled(damage)
	orb.speed = speed
	orb.bounces = bounces
	get_tree().current_scene.add_child(orb)
	orb.global_position = fighter.global_position + Vector3.UP * 1.2 + aim * 0.8
