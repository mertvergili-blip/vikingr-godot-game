shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float sway = 0.06;
uniform float cutoff = 0.4;
global uniform vec3 hero_pos;
global uniform vec3 eye_pos;
global uniform float snow;
global uniform float autumn;
// How strongly this plant turns in autumn, and sinks under the snow.
uniform float turns = 0.0;
uniform float sinks = 0.0;
// How much lighter the leaves are once they have turned.
uniform float bright = 1.0;
// Trees change to a single picture at this distance, each on its own: above
// zero the full tree, which goes there, below zero the picture, which comes.
uniform float reach = 0.0;
varying float up;
varying vec3 shade;
varying float gone;
varying float vary;
varying float veil;

void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	gone = reach == 0.0 ? 0.0 : smoothstep(abs(reach), abs(reach) + 5.0, distance(o, eye_pos));
	vary = fract(sin(dot(o.xz, vec2(12.99, 78.23))) * 4375.5);
	if (reach < 0.0) {
		// The picture turns about its trunk to the eye; half of them are mirrored.
		vec3 to = normalize(vec3(eye_pos.x - o.x, 0.0, eye_pos.z - o.z) + vec3(0.0001, 0.0, 0.0));
		mat3 back = transpose(mat3(MODEL_MATRIX)) / length(MODEL_MATRIX[1].xyz);
		vec3 side = back * vec3(to.z, 0.0, -to.x);
		VERTEX.x *= vary > 0.5 ? 1.0 : -1.0;
		NORMAL = normalize(side * sign(VERTEX.x) * 0.7 + back * to * 0.5 + vec3(0.0, 0.9, 0.0));
		VERTEX = side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
	}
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
	shade = COLOR.rgb;
	// Leaves between the eye and the hero open up.
	vec3 line = hero_pos + vec3(0.0, 1.1, 0.0) - CAMERA_POSITION_WORLD;
	float along = clamp(dot(w - CAMERA_POSITION_WORLD, line) / max(dot(line, line), 0.01), 0.0, 0.92);
	float off = length(w - CAMERA_POSITION_WORLD - line * along);
	veil = dot(line, line) < 120.0 ? (1.0 - smoothstep(1.0, 1.5, off)) * (1.0 - sinks) : 0.0;
	// A bough right at the lens would hang over the whole picture.
	veil = max(veil, (1.0 - smoothstep(2.4, 3.2, length(w - CAMERA_POSITION_WORLD))) * (1.0 - sinks));
	// Wood stands firm, or the trunk under the axe would go.
	veil *= smoothstep(0.0, 0.1, COLOR.a);
	if (reach > 0.0 ? gone > 0.99 : reach < 0.0 && gone < 0.01) { VERTEX = vec3(0.0); }
}

void fragment() {
	vec4 c = texture(tex, UV);
	if (veil > 0.02 || (gone > 0.01 && gone < 0.99)) {
		float grain = fract(52.9829 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711, 0.00584))));
		if (grain < veil * 1.15 || (reach > 0.0 && grain < gone) || (reach < 0.0 && grain >= gone)) { discard; }
	}
	vec3 col = c.rgb * tint * shade * mix(vec3(0.8, 0.85, 0.8), vec3(1.12, 1.05, 0.92), vary);
	float grey = dot(c.rgb * tint, vec3(0.35, 0.5, 0.15)) * shade.g * bright;
	vec3 gold = mix(vec3(2.1, 1.35, 0.35), vec3(2.2, 0.95, 0.28), vary) * grey;
	// Twigs and trunks on the same sheet keep their colour.
	col = mix(col, gold, autumn * turns * smoothstep(0.0, 0.03, c.g - c.r));
	float cover = snow * clamp(smoothstep(0.1, 0.9, up) * 0.55 + (c.g - 0.35) * 0.9 + (shade.r - 0.95) * 0.5, 0.0, 0.7);
	ALBEDO = mix(col, vec3(0.55, 0.59, 0.65), cover);
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	BACKLIGHT = vec3(0.10, 0.11, 0.05);
	ROUGHNESS = 0.9;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = cutoff;
}
