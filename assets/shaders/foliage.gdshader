shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
uniform float sway = 0.06;
uniform float cutoff = 0.4;
global uniform vec3 hero_pos;
global uniform float snow;
global uniform float autumn;
// How strongly this plant turns in autumn, and sinks under the snow.
uniform float turns = 0.0;
uniform float sinks = 0.0;
varying float up;
varying float shade;
varying float vary;
varying float veil;

void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y *= 1.0 - sinks * snow * 0.55;
	up = normalize(mat3(MODEL_MATRIX) * NORMAL).y;
	float t = TIME * 1.4 + w.x * 0.35 + w.z * 0.27;
	VERTEX.x += COLOR.a * sway * (sin(t) + 0.5 * sin(t * 2.3 + w.y));
	VERTEX.z += COLOR.a * sway * 0.6 * cos(t * 0.8);
	// Low plants lean away from whoever walks through them.
	vec3 away = w - hero_pos;
	float near = (1.0 - smoothstep(0.25, 1.15, length(away.xz))) * (1.0 - smoothstep(0.8, 1.6, abs(away.y)));
	vec3 lean = vec3(normalize(away.xz + vec2(0.001)).x, -0.7, normalize(away.xz + vec2(0.001)).y) * near * COLOR.a * 0.38;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(lean, 0.0)).xyz;
	shade = COLOR.r;
	// Leaves between the eye and the hero open up.
	vec3 line = hero_pos + vec3(0.0, 1.1, 0.0) - CAMERA_POSITION_WORLD;
	float along = clamp(dot(w - CAMERA_POSITION_WORLD, line) / max(dot(line, line), 0.01), 0.0, 0.92);
	float off = length(w - CAMERA_POSITION_WORLD - line * along);
	veil = dot(line, line) < 120.0 ? (1.0 - smoothstep(1.0, 1.5, off)) * (1.0 - sinks) : 0.0;
	// A bough right at the lens would hang over the whole picture.
	veil = max(veil, (1.0 - smoothstep(2.4, 3.2, length(w - CAMERA_POSITION_WORLD))) * (1.0 - sinks));
	vary = fract(sin(dot(o.xz, vec2(12.99, 78.23))) * 4375.5);
}

void fragment() {
	vec4 c = texture(tex, UV);
	if (veil > 0.02) {
		float grain = fract(52.9829 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711, 0.00584))));
		if (grain < veil * 1.15) { discard; }
	}
	vec3 col = c.rgb * tint * shade * mix(vec3(0.8, 0.85, 0.8), vec3(1.12, 1.05, 0.92), vary);
	float grey = dot(c.rgb * tint, vec3(0.35, 0.5, 0.15)) * shade;
	vec3 gold = mix(vec3(2.1, 1.35, 0.35), vec3(2.2, 0.95, 0.28), vary) * grey;
	col = mix(col, gold, autumn * turns);
	float cover = snow * clamp(smoothstep(0.1, 0.9, up) * 0.55 + (c.g - 0.35) * 0.9 + (shade - 0.95) * 0.5, 0.0, 0.7);
	ALBEDO = mix(col, vec3(0.55, 0.59, 0.65), cover);
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	BACKLIGHT = vec3(0.10, 0.11, 0.05);
	ROUGHNESS = 0.9;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = cutoff;
}
