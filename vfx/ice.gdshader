shader_type spatial;
render_mode blend_mix, cull_back, specular_schlick_ggx;
// Frosty ice: pale blue, see-through in the middle, bright at the edges
// (fresnel), with slowly shifting cracks/frost noise and a cold glow.

uniform vec4 ice_color : source_color = vec4(0.62, 0.85, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.92, 0.98, 1.0, 1.0);
uniform float opacity : hint_range(0.0, 1.0) = 0.55;
uniform float glow : hint_range(0.0, 4.0) = 0.6;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i + vec3(0, 0, 0)), hash(i + vec3(1, 0, 0)), f.x),
				   mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			   mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
				   mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float frost = noise(world * 6.0 + vec3(0.0, TIME * 0.05, 0.0));
	float cracks = smoothstep(0.48, 0.5, noise(world * 14.0)) * 0.35;
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	vec3 col = mix(ice_color.rgb, edge_color.rgb, clamp(fresnel + frost * 0.25 + cracks, 0.0, 1.0));
	ALBEDO = col;
	ROUGHNESS = 0.08 + frost * 0.2;
	METALLIC = 0.0;
	SPECULAR = 0.9;
	EMISSION = ice_color.rgb * glow * (0.3 + fresnel);
	ALPHA = clamp(opacity + fresnel * 0.4 + cracks, 0.0, 1.0);
}
