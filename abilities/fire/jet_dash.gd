extends DriveMove
## Jet Dash (Shift): fire jets blast you forward and a little up, then you
## hover for a moment (hold Space to climb).

var _jets: Node3D = null


func _cooldown_seconds() -> float:
	return (nums() as FireBalance).jet_cooldown


func _perform() -> void:
	var b: FireBalance = nums()
	drive(b.jet_distance, b.jet_time, &"dash", 4.0)
	Vfx.particles(fighter, fighter.global_position + Vector3.UP * 0.2, Vfx.FIRE, 30, 5.0, 0.4, -1.0, 0.12)
	Vfx.flash(fighter, fighter.global_position + Vector3.UP, Vfx.FIRE, 5.0, 6.0, 0.2)
	Vfx.stop_fire(_jets)
	_jets = Vfx.fire_jets(fighter)  # Fire blasting down out of both feet.


func _after_drive() -> void:
	var b: FireBalance = nums()
	fighter.velocity.y = 0.0
	fighter.start_flight(b.jet_hover_time)  # Hover (gentle fall, Space climbs).
	await get_tree().create_timer(b.jet_hover_time, false, true).timeout
	Vfx.stop_fire(_jets)
	_jets = null
