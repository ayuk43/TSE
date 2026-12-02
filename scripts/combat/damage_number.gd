class_name DamageNumber
extends Label3D
## A number that pops up where a hit landed, floats up and fades out.
## Use: DamageNumber.spawn(self, position, amount, color)

const NORMAL_COLOR := Color(1.0, 0.96, 0.85)
const BIG_COLOR := Color(1.0, 0.62, 0.15)
const PLAYER_HURT_COLOR := Color(1.0, 0.3, 0.3)
const DOT_COLOR := Color(1.0, 0.55, 0.2)  ## Burn ticks and other damage over time.
const HEAL_COLOR := Color(0.35, 1.0, 0.45)


static func spawn(near: Node, world_position: Vector3, amount: float, color: Color = NORMAL_COLOR, big: bool = false, prefix: String = "") -> void:
	if amount <= 0.0 or not near.is_inside_tree():
		return
	var number := DamageNumber.new()
	number.text = prefix + str(roundi(amount))
	number.modulate = color
	number.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	number.no_depth_test = true   # Always visible, even behind the target.
	number.font_size = 96 if big else (64 if color != DOT_COLOR else 44)
	number.outline_size = 14
	number.outline_modulate = Color(0.1, 0.05, 0.02)
	near.get_tree().current_scene.add_child(number)
	# A little sideways jitter so quick hits don't stack exactly on top of each other.
	number.global_position = world_position + Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-0.3, 0.3))

	var tween := number.create_tween()
	tween.set_parallel(true)
	tween.tween_property(number, "position:y", number.position.y + 1.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(number, "modulate:a", 0.0, 0.3).set_delay(0.4)
	tween.chain().tween_callback(number.queue_free)
