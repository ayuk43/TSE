extends Move
## Daichi's Skill 1 (Q): rolls a boulder along the ground. It hits the first
## target for 22 and pushes it back; walls and cover blocks stop it.

@export var projectile_scene: PackedScene
@export var damage: float = 22.0
@export var speed: float = 14.0   ## m/s
@export var push: float = 6.0     ## Knockback (m/s).


func _perform() -> void:
	var aim: Vector3 = fighter.aim_direction()
	fighter.face(aim)
	fighter.start_action(0.35, &"cast", 0.4)
	var boulder := projectile_scene.instantiate() as Projectile
	boulder.direction = aim
	boulder.attacker = fighter
	boulder.damage = scaled(damage)
	boulder.speed = speed
	boulder.push = push
	get_tree().current_scene.add_child(boulder)
	boulder.global_position = fighter.global_position + Vector3.UP * 0.55 + aim * 1.0
