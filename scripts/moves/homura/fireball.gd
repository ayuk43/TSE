extends Move
## Homura's Skill 1 (Q): a fast fireball, 24 damage, with a small explosion on
## impact that hits everything nearby.

@export var projectile_scene: PackedScene
@export var damage: float = 24.0
@export var speed: float = 26.0            ## m/s
@export var explosion_radius: float = 2.0  ## m


func _perform() -> void:
	var aim: Vector3 = fighter.aim_direction()
	fighter.face(aim)
	fighter.start_action(0.25, &"cast", 0.6)
	var projectile := projectile_scene.instantiate() as Projectile
	projectile.direction = aim
	projectile.attacker = fighter
	projectile.damage = scaled(damage)
	projectile.speed = speed
	projectile.explosion_radius = explosion_radius
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = fighter.global_position + Vector3.UP * 1.2 + aim * 0.8
