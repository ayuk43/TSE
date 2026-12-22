extends Move
## Hayate's Skill 1 (Q): three air blades in a fan, 18 damage each.

@export var blade_scene: PackedScene
@export var damage: float = 18.0
@export var blade_count: int = 3
@export var fan_angle_degrees: float = 15.0  ## Angle between neighbouring blades.
@export var speed: float = 28.0
@export var blade_range: float = 17.0


func _perform() -> void:
	fighter.face(fighter.aim_direction())
	fighter.start_action(0.25, &"cast", 0.7)
	var from: Vector3 = fighter.global_position + Vector3.UP * 1.2
	var center: Vector3 = AirAim.direction(fighter, from)
	for i in blade_count:
		var offset: float = deg_to_rad(fan_angle_degrees) * (i - (blade_count - 1) * 0.5)
		var blade := blade_scene.instantiate() as Projectile
		blade.direction = center.rotated(Vector3.UP, offset)
		blade.attacker = fighter
		blade.damage = scaled(damage)
		blade.speed = speed
		blade.lifetime = blade_range / speed
		get_tree().current_scene.add_child(blade)
		var start: Vector3 = from + blade.direction * 0.7
		blade.global_position = start
		blade.look_at(start + blade.direction)
