extends Move
## Gorran's Skill 3 (R): raises a stone wall in front of him for 4 s. It blocks
## movement, attacks and projectiles (for everyone, Gorran included).

@export var duration: float = 4.0
@export var distance: float = 2.0    ## How far in front it rises (m).
@export var width: float = 4.0
@export var height: float = 2.6
@export var thickness: float = 0.8
@export var color: Color = Color(0.5, 0.36, 0.22)


func _perform() -> void:
	var aim: Vector3 = fighter.aim_direction()
	fighter.face(aim)
	fighter.start_action(0.35, &"guard", 0.3)
	var base: Vector3 = fighter.global_position + aim * distance
	TemporaryWall.create(fighter, base, aim, Vector3(width, height, thickness), duration, color)
