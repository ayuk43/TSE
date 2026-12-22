shader_type canvas_item;
// Main menu background: near-black, with four soft glows in the element
// colours (water blue, earth brown, fire red, air white) drifting slowly,
// faint rising sparks, and a dark vignette around the edges.

uniform vec4 base_color : source_color = vec4(0.035, 0.04, 0.06, 1.0);
uniform vec4 water : source_color = vec4(0.16, 0.45, 0.9, 1.0);
uniform vec4 earth : source_color = vec4(0.55, 0.36, 0.18, 1.0);
uniform vec4 fire : source_color = vec4(0.9, 0.25, 0.12, 1.0);
uniform vec4 air : source_color = vec4(0.85, 0.88, 0.95, 1.0);
uniform float glow_strength = 0.22;
// Brightens the glow of the element picked on the Character tab.
uniform vec4 accent : source_color = vec4(0.9, 0.25, 0.12, 1.0);
uniform float accent_strength = 0.12;

float glow(vec2 uv, vec2 center, float size) {
	float d = length(uv - center);
	return exp(-d * d / (size * size));
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float aspect = 1.0 / max(SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y, 0.0001);
	vec2 p = vec2(uv.x * aspect, uv.y);
	float t = TIME * 0.05;
	vec3 col = base_color.rgb;
	col += water.rgb * glow(p, vec2((0.15 + 0.06 * sin(t * 1.3)) * aspect, 0.75 + 0.08 * cos(t)), 0.35) * glow_strength;
	col += earth.rgb * glow(p, vec2((0.85 + 0.05 * cos(t * 0.9)) * aspect, 0.85 + 0.05 * sin(t * 1.7)), 0.4) * glow_strength;
	col += fire.rgb * glow(p, vec2((0.8 + 0.07 * sin(t * 1.1 + 2.0)) * aspect, 0.2 + 0.06 * cos(t * 1.4)), 0.33) * glow_strength;
	col += air.rgb * glow(p, vec2((0.2 + 0.05 * cos(t * 1.5 + 1.0)) * aspect, 0.15 + 0.05 * sin(t)), 0.3) * glow_strength * 0.6;
	col += accent.rgb * glow(p, vec2(0.5 * aspect, 1.1), 0.7) * accent_strength;

	// Sparks: a few tiny points drifting upward.
	vec2 cell = floor(vec2(uv.x * 40.0, uv.y * 22.0 + TIME * 0.6));
	float h = hash(cell);
	vec2 inner = fract(vec2(uv.x * 40.0, uv.y * 22.0 + TIME * 0.6)) - vec2(h, fract(h * 7.3));
	float spark = step(0.965, h) * smoothstep(0.06, 0.0, length(inner));
	col += mix(fire.rgb, air.rgb, fract(h * 13.0)) * spark * 0.35 * (1.0 - uv.y);

	// Vignette.
	float v = smoothstep(1.15, 0.35, length((uv - 0.5) * vec2(1.3, 1.0)));
	COLOR = vec4(col * mix(0.45, 1.0, v), 1.0);
}
