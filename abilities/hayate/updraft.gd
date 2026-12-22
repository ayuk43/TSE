extends Move
## Hayate's Skill 3 (R): a gust launches her into the air, then she can fly for up
## to 3 s: hold Space to climb, otherwise she glides down slowly. She can use
## her attacks while flying (her projectiles angle down at the floor).

@export var launch_speed: float = 10.0  ## Upward speed (m/s); about 5 m high.
@export var flight_time: float = 3.0


func _perform() -> void:
	fighter.velocity.y = launch_speed
	fighter.start_flight(flight_time)
	Vfx.burst(fighter, fighter.global_position + Vector3.UP * 0.3, 1.2, Vfx.AIR, 0.3)
	Vfx.ground_circle(fighter, fighter.global_position, 1.5, Vfx.AIR, 0.4, 0.5)


func hud_status() -> String:
	return "Flying %.1fs" % fighter.flight_time_left if fighter.flight_time_left > 0.0 else super()


func status_text() -> String:
	return "Flying: hold Space to climb (%.1fs)" % fighter.flight_time_left if fighter.flight_time_left > 0.0 else ""
