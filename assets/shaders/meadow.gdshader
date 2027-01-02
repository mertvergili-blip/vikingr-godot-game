shader_type spatial;
render_mode cull_disabled, specular_disabled, world_vertex_coords;
// Grass that stands wherever the eye is: every clump keeps its own place on
// the ground and steps to the far side of the field when left behind.
uniform sampler2D height_tex : filter_nearest, repeat_disable;
uniform sampler2D open_tex : filter_linear, repeat_disable;
uniform sampler2D grass_tex : source_color, filter_linear_mipmap;
uniform sampler2D noise_tex : filter_linear_mipmap;
uniform float world = 420.0;
uniform float cells = 168.0;
uniform float open_extent = 80.0;
uniform float field = 26.0;
uniform float ahead = 8.0;
global uniform vec3 hero_pos;
global uniform float snow;
global uniform float autumn;
global uniform float wetness;
varying vec3 tone;

float ground(vec2 p) {
	vec2 g = (p / world + 0.5) * cells;
	ivec2 i = ivec2(floor(g));
	vec2 f = fract(g);
	float b = texelFetch(height_tex, i + ivec2(1, 0), 0).r;
	float c = texelFetch(height_tex, i + ivec2(0, 1), 0).r;
	if (f.x + f.y <= 1.0) {
		float a = texelFetch(height_tex, i, 0).r;
		return a + (b - a) * f.x + (c - a) * f.y;
	}
	float d = texelFetch(height_tex, i + ivec2(1, 1), 0).r;
	return d + (c - d) * (1.0 - f.x) + (b - d) * (1.0 - f.y);
}

void vertex() {
	vec3 look = -INV_VIEW_MATRIX[2].xyz;
	vec2 eye = INV_VIEW_MATRIX[3].xz + normalize(look.xz + vec2(0.0001)) * ahead;
	vec2 home = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz;
	vec2 at = home + field * floor((eye - home) / field + 0.5);
	vec2 n1 = textureLod(noise_tex, at * 0.012, 0.0).rg;
	float wild = textureLod(noise_tex, at * 0.05, 0.0).b;
	float open = textureLod(open_tex, at / (2.0 * open_extent) + 0.5, 0.0).r;
	// Thins out towards the edge of the field and along the trodden ground.
	float rim = 1.0 - smoothstep(field * 0.30, field * 0.49, length(at - eye));
	float pick = fract(sin(dot(home, vec2(12.99, 78.23))) * 4375.5);
	float tall = smoothstep(pick * 0.55, pick * 0.55 + 0.35, open) * mix(0.55, 1.35, wild) * mix(0.75, 1.15, pick) * rim;
	tall *= 1.0 - snow * 0.75;
	vec3 v = VERTEX - vec3(home.x, 0.0, home.y);
	vec2 spot = at + v.xz;
	float up = COLOR.a;
	// Gusts run over the field as long waves.
	float gust = sin(TIME * 0.9 - at.x * 0.22 - at.y * 0.13 + n1.r * 5.0);
	vec2 lean = vec2(0.10 + 0.09 * gust + 0.02 * sin(TIME * 5.0 + pick * 30.0), 0.05 * gust);
	vec2 away = spot - hero_pos.xz;
	float near = 1.0 - smoothstep(0.15, 0.85, length(away));
	lean += normalize(away + vec2(0.001)) * near * 0.30;
	float h = v.y * tall * (1.0 - near * 0.55);
	spot += lean * up * up * tall;
	float y = ground(at + v.xz);
	VERTEX = vec3(spot.x, y - 0.02 + h, spot.y);
	if (tall < 0.06) { VERTEX = vec3(at.x, y - 1.0, at.y); }
	// The same green as the ground below it, brighter towards the tip.
	vec3 g = mix(textureLod(grass_tex, at * 0.33, 5.0).rgb, textureLod(grass_tex, at.yx * 0.071, 4.0).rgb, 0.45);
	g *= mix(vec3(0.72, 0.80, 0.66), vec3(1.12, 1.02, 0.80), smoothstep(0.3, 0.75, n1.r));
	g = mix(g, g * vec3(1.45, 1.02, 0.55), autumn * (0.45 + 0.4 * n1.g));
	vec3 straw = mix(g, vec3(0.25, 0.20, 0.09), step(0.86, COLOR.r) * (0.35 + 0.4 * autumn));
	tone = straw * mix(0.55, 1.55, up) * (0.85 + 0.3 * pick);
	tone = mix(tone, vec3(0.55, 0.59, 0.65), snow * up * 0.7) * mix(1.0, 0.7, wetness);
	NORMAL = normalize(vec3(lean.x * 0.6, 1.0, lean.y * 0.6 + 0.05));
}

void fragment() {
	ALBEDO = tone;
	ROUGHNESS = 0.9;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
