// Water you can wrap around any mesh (shields, waves, whips, tentacles, water
// balls): two scrolling ripple normal maps, light bending through it, a bright
// rim, foam and caustic sparkles.
// Adapted for Godot 4 and small objects from "Realistic Water Shader"
// Copyright (c) 2019 UnionBytes, Achim Menzel (alias AiYori) - MIT licence,
// see res://assets/textures/water/LICENSE_realistic_water.md.
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_always, specular_schlick_ggx;

uniform float opacity = 0.75;
uniform vec4 tint : source_color = vec4(0.2, 0.55, 1.0, 1.0);
uniform sampler2D normal_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_b : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D uv_motion : filter_linear_mipmap, repeat_enable;
uniform sampler2D foam : filter_linear_mipmap, repeat_enable;
uniform sampler2D caustic : filter_linear_mipmap, repeat_enable;
uniform sampler2D surface : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float ripple_scale = 0.9;
uniform float flow_speed = 0.12;
uniform float refraction = 0.04;
// 1 = normal foam at the edges, 0 = none (thin shapes like tentacles).
uniform float foam_amount = 1.0;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// Samples a texture from the two world planes the surface faces most.
vec4 planar(sampler2D t, vec2 offset, float s) {
	vec3 w = abs(world_normal);
	vec4 side = texture(t, (world_pos.zy + world_pos.xy * 0.5) * s + offset);
	vec4 top = texture(t, world_pos.xz * s + offset);
	return mix(side, top, smoothstep(0.4, 0.8, w.y));
}

void fragment() {
	vec2 flow = vec2(flow_speed, flow_speed * 0.8) * TIME;
	vec2 wobble = (planar(uv_motion, flow * 0.5, ripple_scale * 0.25).rg * 2.0 - 1.0) * 0.04;
	vec3 n = planar(normal_a, wobble - flow * 2.0, ripple_scale).rgb * 0.7
		+ planar(normal_b, wobble + flow, ripple_scale * 0.6).rgb * 0.3;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 1.0;

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec2 bend = (n.xy * 2.0 - 1.0) * refraction;
	vec3 behind = textureLod(screen_tex, SCREEN_UV + bend, 1.5).rgb;

	vec3 photo = planar(surface, flow * 0.3, 0.35).rgb;
	vec3 body = mix(tint.rgb, photo, 0.35);
	float foam_mask = smoothstep(0.55, 0.9, planar(foam, -flow * 1.5, 1.6).r) * smoothstep(0.35, 0.9, fresnel) * foam_amount;
	float sparkle = pow(planar(caustic, flow * 1.2, 0.8).r, 2.0);

	ALBEDO = mix(body * 0.55, vec3(0.95), foam_mask);
	// Light from behind, bent and tinted, shows through the water.
	EMISSION = behind * tint.rgb * 1.1 * (1.0 - fresnel) + tint.rgb * sparkle * 0.4;
	ROUGHNESS = mix(0.04, 0.6, foam_mask);
	METALLIC = 0.0;
	SPECULAR = 0.7;
	ALPHA = clamp(mix(opacity, 1.0, fresnel * 0.8) + foam_mask * 0.3, 0.0, 1.0);
}
