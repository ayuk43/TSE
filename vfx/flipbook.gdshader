// Plays a sprite sheet on a camera-facing quad, looping (fireball cores etc.).
// Only the first `frame_count` cells are used, so sheets with empty cells at
// the end don't flash.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D sheet : source_color, filter_linear_mipmap;
uniform vec2 frames = vec2(8.0, 7.0);
uniform int frame_count = 50;
uniform float fps = 30.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float energy = 1.5;
// Each copy starts at a different frame.
instance uniform float time_offset = 0.0;

void vertex() {
	// Face the camera but keep the node's scale.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz),
		INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz),
		INV_VIEW_MATRIX[2] * length(MODEL_MATRIX[2].xyz),
		MODEL_MATRIX[3]);
}

void fragment() {
	float frame = mod(floor((TIME + time_offset) * fps), float(frame_count));
	vec2 cell = vec2(mod(frame, frames.x), floor(frame / frames.x));
	vec4 c = texture(sheet, (cell + UV) / frames);
	ALBEDO = c.rgb * tint.rgb * energy;
	ALPHA = c.a * tint.a;
}
