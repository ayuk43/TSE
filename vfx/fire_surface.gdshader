// Living fire on a mesh: a real flame photo scrolls upward, wobbles and glows.
// Edges facing away from the camera fade, so balls and ropes look soft.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D flames : source_color, filter_linear_mipmap, repeat_enable;
uniform float opacity = 0.9;
uniform float energy = 2.5;
uniform float speed = 0.6;
uniform float scale = 0.6;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Two layers of the photo moving at different speeds = constantly changing flames.
	vec2 uv = vec2(world_pos.x + world_pos.z, world_pos.y) * scale;
	float wobble = sin(world_pos.y * 6.0 - TIME * 7.0) * 0.03;
	vec3 a = texture(flames, uv + vec2(wobble, -TIME * speed)).rgb;
	vec3 b = texture(flames, uv * 1.7 + vec2(-wobble, -TIME * speed * 1.6)).rgb;
	vec3 fire = max(a, b * 0.9);
	fire *= fire * 1.6;  // More contrast: dark gaps between bright flame tongues.
	float facing = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float soft = smoothstep(0.05, 0.6, facing);
	ALBEDO = fire * energy * soft * opacity;
}
