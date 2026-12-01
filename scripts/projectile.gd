class_name Projectile
extends Area3D
## A simple elemental projectile. It flies straight, damages anything that has a
## take_damage() method, and disappears when it hits something or times out.

@export var speed: float = 18.0
@export var damage: float = 20.0
@export var lifetime: float = 3.0

var direction: Vector3 = Vector3.FORWARD  # Set by whoever spawns the projectile.

var _age: float = 0.0
var _has_hit: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	_age += delta
	if _age >= lifetime:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if _has_hit:
		return  # Avoid hitting two things in the same frame.
	_has_hit = true
	if body.has_method("take_damage"):
		body.take_damage(damage)
	queue_free()
