extends ElementMove
## Earth Wall (Q): a wall of stone rises in front of you. It blocks attacks and
## projectiles until it has taken enough damage, then it breaks.


func _cooldown_seconds() -> float:
	return (nums() as EarthBalance).wall_cooldown


func _perform() -> void:
	var b: EarthBalance = nums()
	var aim: Vector3 = fighter.aim_direction()
	fighter.start_action(0.35, &"guard", 0.0)
	var base: Vector3 = fighter.global_position + aim * 2.0
	TerrainPiece.create_box(fighter, base, aim, Vector3(b.wall_width, b.wall_height, 0.8),
			TerrainPiece.Substance.EARTH, b.wall_health, b.wall_time)
	Vfx.dust(fighter, base, b.wall_width * 0.5, 30)
	Player.shake_near(fighter, base, 0.12, 0.3, 12.0)
