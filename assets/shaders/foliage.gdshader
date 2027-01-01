shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
uniform float sway = 0.06;
uniform float cutoff = 0.4;
global uniform vec3 hero_pos;
varying float shade;
varying float vary;

void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 1.4 + w.x * 0.35 + w.z * 0.27;
	VERTEX.x += COLOR.a * sway * (sin(t) + 0.5 * sin(t * 2.3 + w.y));
	VERTEX.z += COLOR.a * sway * 0.6 * cos(t * 0.8);
	// Low plants lean away from whoever walks through them.
	vec3 away = w - hero_pos;
	float near = (1.0 - smoothstep(0.25, 1.15, length(away.xz))) * (1.0 - smoothstep(0.8, 1.6, abs(away.y)));
	vec3 lean = vec3(normalize(away.xz + vec2(0.001)).x, -0.7, normalize(away.xz + vec2(0.001)).y) * near * COLOR.a * 0.38;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(lean, 0.0)).xyz;
	shade = COLOR.r;
	vary = fract(sin(dot(o.xz, vec2(12.99, 78.23))) * 4375.5);
}

void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb * tint * shade * mix(vec3(0.8, 0.85, 0.8), vec3(1.12, 1.05, 0.92), vary);
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	BACKLIGHT = vec3(0.10, 0.11, 0.05);
	ROUGHNESS = 0.9;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = cutoff;
}
