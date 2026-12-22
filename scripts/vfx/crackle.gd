class_name Crackle
extends Node3D
## Little electric sparks jumping around its parent (lightning bolts, charged
## hands). Add as a child; it flickers for as long as the parent lives.

@export var radius: float = 0.35
@export var color: Color = Color(0.7, 0.85, 1.0)
var _wait: float = 0.0


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = randf_range(0.03, 0.08)
	var a: Vector3 = global_position + _random_offset()
	var b: Vector3 = global_position + _random_offset()
	Vfx.zap(self, a, b, color, 0.025, 0.06, 2)


func _random_offset() -> Vector3:
	return Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() * radius * randf_range(0.4, 1.0)
