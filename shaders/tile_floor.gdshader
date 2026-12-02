shader_type spatial;
// Yellow tiled floor. Tiles are laid out in world space, so they line up
// no matter how big the floor mesh is. All values can be tuned in the
// Inspector (select Arena/Floor/Block -> Mesh -> Material -> Shader Parameters).

uniform vec3 tile_color : source_color = vec3(0.82, 0.65, 0.24);
uniform vec3 grout_color : source_color = vec3(0.69, 0.54, 0.19);
uniform float tile_size = 2.0;            // metres per tile
uniform float grout_width = 0.05;         // metres
uniform float tile_variation = 0.03;      // small brightness change per tile (0 = none)
uniform float roughness_value : hint_range(0.0, 1.0) = 0.8;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 p = world_pos.xz / tile_size;
	vec2 cell = floor(p);
	// Distance (in tiles) from this pixel to the nearest tile edge.
	vec2 f = abs(fract(p) - 0.5);
	float edge = 0.5 - max(f.x, f.y);
	// Soften the line by the pixel size so distant grout fades instead of shimmering.
	float aa = fwidth(edge) * 1.5;
	float half_grout = 0.5 * grout_width / tile_size;
	float grout = 1.0 - smoothstep(half_grout - aa, half_grout + aa, edge);
	vec3 tile = tile_color * (1.0 + (hash(cell) - 0.5) * 2.0 * tile_variation);
	ALBEDO = mix(tile, grout_color, grout);
	ROUGHNESS = roughness_value;
}
