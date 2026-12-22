extends ComboAttack
## Hayate's basic combo (left click): very fast cuts, 8 / 8 / 14. The third hit
## sends out a short wind blade instead of a close hit, so it reaches further.

@export var blade_scene: PackedScene
@export var blade_range: float = 7.0  ## m
@export var blade_speed: float = 30.0


func _on_hit_frame(index: int) -> void:
	if index < 2:
		super(index)
		return
	if not is_instance_valid(fighter) or fighter.get_move(Slot.BASIC) != self:
		return
	var from: Vector3 = fighter.global_position + Vector3.UP * 1.2
	var blade := blade_scene.instantiate() as Projectile
	blade.direction = AirAim.direction(fighter, from)
	from += blade.direction * 0.5
	blade.attacker = fighter
	blade.damage = scaled(damage[2])
	blade.speed = blade_speed
	blade.lifetime = blade_range / blade_speed
	blade.push = knockback[2]
	get_tree().current_scene.add_child(blade)
	blade.global_position = from
	blade.look_at(from + blade.direction)
