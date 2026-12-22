class_name AbilityIcon
extends Control
## One ability button on the HUD: a drawn symbol for the move, its key, a dark
## "clock hand" sweep while it's on cooldown (with seconds left), or - for the
## ultimate - an energy fill that glows when full.

const SIZE: float = 64.0

var move: Move
var key_text: String = ""
var accent: Color = Color.WHITE
var is_ultimate: bool = false
var energy_fraction: float = 0.0

var _font: Font


func _init() -> void:
	custom_minimum_size = Vector2(SIZE, SIZE + 22.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_font = get_theme_default_font()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if move == null:
		return
	var box := Rect2(Vector2.ZERO, Vector2(SIZE, SIZE))
	var ready: bool = _is_ready()
	var t: float = Time.get_ticks_msec() / 1000.0
	# Background and frame.
	draw_rect(box, Color(0.05, 0.06, 0.09, 0.82))
	if is_ultimate:
		var fill: float = clampf(energy_fraction, 0.0, 1.0)
		draw_rect(Rect2(0.0, SIZE * (1.0 - fill), SIZE, SIZE * fill), Color(accent, 0.28 if fill < 1.0 else 0.4 + 0.15 * sin(t * 6.0)))
	var frame: Color = accent if ready else Color(accent, 0.35)
	draw_rect(box, frame, false, 3.0 if ready else 2.0)
	if is_ultimate and energy_fraction >= 1.0:
		draw_rect(box.grow(3.0 + 2.0 * sin(t * 6.0)), Color(accent, 0.6), false, 2.0)  # Glow when full.
	# The symbol.
	_draw_symbol(String(move.get("icon")) if move.get("icon") != null else "orb", box.grow(-12.0), Color(accent, 1.0 if ready else 0.45))
	# Cooldown sweep and seconds.
	if not is_ultimate and not ready:
		var fraction: float = move.fighter.cooldowns.fraction_left(move.slot_id())
		_draw_sweep(box, fraction)
		var seconds: String = "%.1f" % move.fighter.cooldowns.time_left(move.slot_id())
		_text(seconds, box.get_center() + Vector2(0, 7), 20, Color.WHITE)
	elif is_ultimate and energy_fraction < 1.0:
		_text("%d%%" % floori(energy_fraction * 100.0), Vector2(SIZE * 0.5, SIZE - 6.0), 13, Color(1, 1, 1, 0.85))
	# Key under the icon.
	_text(key_text, Vector2(SIZE * 0.5, SIZE + 17.0), 15, Color.WHITE if ready else Color(0.7, 0.72, 0.78))


func _is_ready() -> bool:
	if is_ultimate:
		return energy_fraction >= 1.0 and move.fighter.can_act()
	return move.fighter.cooldowns.is_ready(move.slot_id())


## Dark pie covering the part of the cooldown still left (clockwise from the top).
func _draw_sweep(box: Rect2, fraction: float) -> void:
	if fraction <= 0.0:
		return
	var center: Vector2 = box.get_center()
	var points := PackedVector2Array([center])
	var steps: int = 32
	var radius: float = SIZE  # Big enough to cover the corners; clipped below.
	for i in steps + 1:
		var angle: float = -PI / 2.0 + TAU * (1.0 - fraction) + TAU * fraction * float(i) / steps
		var p: Vector2 = center + Vector2(cos(angle), sin(angle)) * radius
		points.append(Vector2(clampf(p.x, 0.0, SIZE), clampf(p.y, 0.0, SIZE)))
	draw_colored_polygon(points, Color(0.0, 0.0, 0.0, 0.62))


func _text(text: String, center: Vector2, size: int, color: Color) -> void:
	var width: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string_outline(_font, Vector2(center.x - width * 0.5, center.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0, 0, 0, 0.8))
	draw_string(_font, Vector2(center.x - width * 0.5, center.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## Simple line-art symbols, one per kind of move.
func _draw_symbol(kind: String, r: Rect2, c: Color) -> void:
	var cx: float = r.get_center().x
	var cy: float = r.get_center().y
	var w: float = r.size.x
	match kind:
		"whip", "wave":
			var pts := PackedVector2Array()
			for i in 21:
				var x: float = r.position.x + w * i / 20.0
				pts.append(Vector2(x, cy + sin(i / 20.0 * TAU * 1.2) * w * 0.22))
			draw_polyline(pts, c, 4.0, true)
			if kind == "wave":
				draw_polyline(_shift(pts, Vector2(0, 10)), Color(c, 0.6), 3.0, true)
		"orb", "boulder", "sphere":
			draw_circle(Vector2(cx, cy), w * (0.42 if kind == "sphere" else 0.3), Color(c, 0.35))
			draw_arc(Vector2(cx, cy), w * (0.42 if kind == "sphere" else 0.3), 0, TAU, 32, c, 3.0, true)
			if kind == "boulder":
				draw_line(Vector2(cx - 8, cy - 4), Vector2(cx + 2, cy + 6), c, 2.0)
				draw_line(Vector2(cx + 2, cy + 6), Vector2(cx + 9, cy - 2), c, 2.0)
			elif kind == "sphere":
				draw_arc(Vector2(cx, cy), w * 0.25, 0, TAU, 24, Color(c, 0.7), 2.0, true)
		"burst", "quake":
			for i in 8:
				var a: float = TAU * i / 8.0
				var d := Vector2(cos(a), sin(a))
				draw_line(Vector2(cx, cy) + d * w * 0.15, Vector2(cx, cy) + d * w * 0.48, c, 3.0, true)
			if kind == "quake":
				draw_polyline(PackedVector2Array([Vector2(r.position.x, cy + 12), Vector2(cx - 6, cy + 4), Vector2(cx + 2, cy + 14), Vector2(r.end.x, cy + 6)]), c, 3.0, true)
		"dash", "slide", "surf":
			for i in 3:
				var y: float = cy + (i - 1) * 9.0
				draw_line(Vector2(r.position.x + i * 4.0, y), Vector2(r.end.x - 6.0, y), Color(c, 1.0 - i * 0.25), 3.0, true)
			draw_polyline(PackedVector2Array([Vector2(r.end.x - 14, cy - 12), Vector2(r.end.x, cy), Vector2(r.end.x - 14, cy + 12)]), c, 3.0, true)
			if kind == "surf":
				draw_rect(Rect2(r.position.x + 4, r.end.y - 8, w - 8, 6), c)
		"bolt":
			draw_polyline(PackedVector2Array([Vector2(cx + 6, r.position.y), Vector2(cx - 6, cy), Vector2(cx + 5, cy), Vector2(cx - 7, r.end.y)]), c, 4.0, true)
		"spike", "slice":
			for i in 3:
				var y: float = cy + (i - 1) * 12.0
				if kind == "spike":
					draw_colored_polygon(PackedVector2Array([Vector2(r.position.x, y - 4), Vector2(r.end.x, y), Vector2(r.position.x, y + 4)]), Color(c, 0.8))
			if kind == "slice":
				draw_arc(Vector2(cx - w * 0.3, cy), w * 0.55, -0.9, 0.9, 20, c, 4.0, true)
				draw_arc(Vector2(cx - w * 0.38, cy), w * 0.45, -0.8, 0.8, 20, Color(c, 0.5), 2.0, true)
		"shield":
			draw_arc(Vector2(cx, cy + 6), w * 0.45, PI, TAU, 24, c, 4.0, true)
			draw_arc(Vector2(cx, cy + 6), w * 0.3, PI, TAU, 24, Color(c, 0.5), 2.0, true)
		"vortex", "tornado", "glide":
			for i in 4:
				var radius: float = w * (0.12 + i * 0.1)
				var y: float = cy + (i - 1.5) * 7.0 if kind == "tornado" else cy
				draw_arc(Vector2(cx, y), radius * (1.0 if kind != "tornado" else 0.6 + i * 0.25), i * 0.8, i * 0.8 + PI * 1.4, 16, Color(c, 1.0 - i * 0.15), 3.0, true)
			if kind == "glide":
				draw_polyline(PackedVector2Array([Vector2(cx - 12, cy + 14), Vector2(cx, cy - 14), Vector2(cx + 12, cy + 14)]), c, 3.0, true)
		"wall", "column":
			if kind == "wall":
				for row in 3:
					for col in 3:
						draw_rect(Rect2(r.position.x + col * w / 3.0 + (4.0 if row % 2 else 0.0), r.position.y + 6 + row * 11.0, w / 3.0 - 3.0, 9.0), c, false, 2.0)
			else:
				draw_rect(Rect2(cx - 7, r.position.y + 4, 14, w - 4), Color(c, 0.4))
				draw_rect(Rect2(cx - 7, r.position.y + 4, 14, w - 4), c, false, 2.0)
				draw_line(Vector2(cx, r.position.y - 4), Vector2(cx, r.position.y + 2), c, 2.0)
		"tentacle":
			for i in 4:
				var a: float = -PI + PI * (i + 0.5) / 4.0
				var pts := PackedVector2Array()
				for s in 9:
					var t: float = s / 8.0
					pts.append(Vector2(cx, cy + 10) + Vector2(cos(a), sin(a)) * w * 0.48 * t + Vector2(sin(t * 6.0 + i) * 3.0, 0))
				draw_polyline(pts, c, 3.0, true)
		_:
			# "fist" and anything unknown: a fist-ish block with knuckles.
			draw_rect(Rect2(cx - 12, cy - 8, 24, 18), Color(c, 0.35))
			draw_rect(Rect2(cx - 12, cy - 8, 24, 18), c, false, 2.0)
			for k in 3:
				draw_line(Vector2(cx - 12 + 8 * (k + 1), cy - 8), Vector2(cx - 12 + 8 * (k + 1), cy - 2), c, 2.0)


func _shift(points: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(p + by)
	return out
