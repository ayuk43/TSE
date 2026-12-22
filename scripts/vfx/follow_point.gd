class_name FollowPoint
extends Node3D
## Sits on a moving spot every frame (a bone of a character, or a point on a
## node) but keeps the world's up and down and its own size. Effects such as
## the Jet Dash fire jets hang under it, so they always blast straight down out
## of the feet, whatever pose the leg is in.

## Follow this bone of `skeleton` (if set and found)...
var skeleton: Skeleton3D = null
var bone: int = -1
## ...otherwise this node, plus `offset` (in the world's directions).
var target: Node3D = null
var offset: Vector3 = Vector3.ZERO


func _ready() -> void:
	top_level = true
	_snap()


func _process(_delta: float) -> void:
	_snap()


func _snap() -> void:
	if skeleton != null and is_instance_valid(skeleton) and bone >= 0:
		global_position = skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin + offset
	elif target != null and is_instance_valid(target):
		global_position = target.global_position + offset
