shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform sampler2D noise_tex : filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.03, 0.10, 0.13);
uniform vec3 shallow : source_color = vec3(0.13, 0.30, 0.29);
uniform vec3 sky_color : source_color = vec3(0.6, 0.68, 0.74);
uniform float swell = 0.0;
// Clock of the big swell, so a ship can ride the very same wave.
uniform float sea_clock = 0.0;
// Turns world places into ship places; the sea stays out of the hull.
uniform mat4 to_hull;
uniform float has_hull = 0.0;
uniform sampler2D hull_width : filter_linear, repeat_disable;
uniform mat4 to_boat;
uniform float has_boat = 0.0;
global uniform float snow;
varying vec3 wpos;
varying float depth_m;
varying vec3 hull;
varying vec3 boat;

// Three crossing waves; returns height and the slope along x and z.
vec3 wave(vec2 p, float t) {
	vec2 da = vec2(0.42, 0.20);
	vec2 db = vec2(-0.18, 0.55);
	vec2 dc = vec2(0.75, 0.62);
	float a = dot(p, da) + t * 1.15;
	float b = dot(p, db) + t * 1.45;
	float c = dot(p, dc) + t * 1.9;
	return vec3(sin(a), cos(a) * da) * 0.085 + vec3(sin(b), cos(b) * db) * 0.07 + vec3(sin(c), cos(c) * dc) * 0.035;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	depth_m = COLOR.r * 8.0;
	float a = smoothstep(0.3, 2.5, depth_m) * (1.0 - 0.6 * snow * (1.0 - smoothstep(2.0, 5.0, depth_m)));
	VERTEX.y += a * wave(wpos.xz, TIME).x;
	VERTEX.y += swell * (sin(wpos.z * 0.16 + sea_clock * 1.1) * 0.6 + sin(wpos.x * 0.11 + wpos.z * 0.05 + sea_clock * 0.8) * 0.45);
	hull = (to_hull * (MODEL_MATRIX * vec4(VERTEX, 1.0))).xyz;
	boat = (to_boat * (MODEL_MATRIX * vec4(VERTEX, 1.0))).xyz;
}

// Half the hull's width was measured off the model (tools/fit_ship.py): along
// the picture from bow to stern, 15 m; down it from -0.9 to 1.5 m, white 2 m.
bool aboard(vec3 p) {
	vec2 at = vec2((p.z + 7.5) / 15.0, (p.y + 0.9) / 2.4);
	if (at.x < 0.0 || at.x > 1.0 || at.y < 0.0 || at.y > 1.0) {
		return false;
	}
	vec2 uv = (at * vec2(127.0, 47.0) + 0.5) / vec2(128.0, 48.0);
	return abs(p.x) < textureLod(hull_width, uv, 0.0).r * 2.0 - 0.03;
}

// The same curves as the planks in Rowboat.
bool in_boat(vec3 p) {
	float t = abs(p.z) / 2.2;
	if (t >= 1.0) {
		return false;
	}
	float beam = 0.78 * pow(1.0 - t * t, 0.6) + 0.03;
	float sheer = 0.42 + 0.42 * pow(t, 3.2);
	float keel = -0.30 + 0.50 * pow(t, 4.0);
	float u = pow(clamp((p.y - keel) / (sheer - keel), 0.0, 1.0), 0.588);
	// As far as the outer face of the planks.
	return abs(p.x) < beam * sqrt(u) + 0.02 * (1.0 - pow(t, 6.0));
}

void fragment() {
	if (has_boat > 0.5 && in_boat(boat)) {
		discard;
	}
	if (has_hull > 0.5 && aboard(hull)) {
		discard;
	}
	vec3 a = texture(normal_tex, wpos.xz * 0.07 + vec2(0.012, 0.02) * TIME).xyz * 2.0 - 1.0;
	vec3 b = texture(normal_tex, wpos.zx * 0.031 - vec2(0.011, 0.006) * TIME).xyz * 2.0 - 1.0;
	float far = clamp(length(wpos - CAMERA_POSITION_WORLD) / 160.0, 0.0, 1.0);
	vec2 s = (a.xy + b.xy) * mix(0.16, 0.05, far);
	vec2 slope = wave(wpos.xz, TIME).yz * smoothstep(0.3, 2.5, depth_m) * (1.0 - far * 0.6);
	vec3 n = normalize(vec3(s.x - slope.x * 1.6, 1.0, s.y - slope.y * 1.6));
	vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
	float fres = 0.03 + 0.97 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 5.0);
	float nz = texture(noise_tex, wpos.xz * 0.16 + TIME * 0.015).g;
	float lap = sin(depth_m * 7.0 - TIME * 1.3 + nz * 5.0) * 0.5 + 0.5;
	float foam = (1.0 - smoothstep(0.02, 0.85, depth_m)) * smoothstep(0.45, 0.75, nz + lap * 0.3);
	vec3 c = mix(shallow, deep, smoothstep(0.1, 3.5, depth_m));
	c = mix(c, sky_color, clamp(fres, 0.0, 0.3));
	ALBEDO = mix(c, vec3(0.9), foam * 0.75);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = mix(0.14, 0.7, foam);
	SPECULAR = 0.3;
	// Sheets of ice grow out from the shore.
	float ice = smoothstep(0.05, 0.16, snow * 1.5 - depth_m * 0.45 - texture(noise_tex, wpos.xz * 0.05).r * 0.9);
	float crack = smoothstep(0.035, 0.0, abs(textureLod(noise_tex, wpos.xz * 0.022, 2.0).g - 0.5));
	ALBEDO = mix(ALBEDO, mix(vec3(0.44, 0.54, 0.62), vec3(0.20, 0.31, 0.39), crack * 0.6 + nz * 0.3), ice);
	NORMAL = normalize(mix(NORMAL, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), ice));
	ROUGHNESS = mix(ROUGHNESS, 0.35, ice);
	ALPHA = max(ice * 0.97, clamp(mix(0.35, 0.96, smoothstep(0.0, 1.8, depth_m)) + fres * 0.5 + foam, 0.0, 1.0));
}
