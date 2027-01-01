shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Each bird keeps its own circle: x radius, y speed, z height swing, w phase.
varying vec3 tone;

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	float t = TIME * own.y + own.w * TAU;
	float beat = TIME * 7.0 + own.w * 40.0;
	// Gulls glide for a while between short bursts of flapping.
	float flap = smoothstep(0.1, 0.6, sin(TIME * 0.45 + own.w * 30.0));
	float span = abs(VERTEX.x);
	vec3 v = VERTEX;
	v.y += span * (0.16 + sin(beat - span * 1.2) * 0.42 * flap);
	float bank = 0.35 * sign(own.y);
	v.xy = mat2(vec2(cos(bank), sin(bank)), vec2(-sin(bank), cos(bank))) * v.xy;
	float yaw = -t;
	v.xz = mat2(vec2(cos(yaw), -sin(yaw)), vec2(sin(yaw), cos(yaw))) * (v.xz * vec2(1.0, -sign(own.y)) * vec2(1.0, -1.0));
	VERTEX = v + vec3(cos(t) * own.x, sin(t * 0.7 + own.w * 9.0) * own.z, sin(t) * own.x);
	tone = COLOR.rgb;
}

void fragment() {
	ALBEDO = tone;
	BACKLIGHT = vec3(0.3);
	ROUGHNESS = 0.9;
}
