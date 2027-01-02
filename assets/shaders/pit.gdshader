shader_type spatial;
render_mode cull_disabled;
// A dug hole drawn on a flat lid: the eye's ray is followed down to the wall
// or the floor, so the hole has depth without touching the ground itself.
uniform sampler2D soil : source_color, repeat_enable, filter_linear_mipmap;
uniform float depth = 0.3;
uniform float wide = 0.4;
// Water that seeps in once it is deep: 0..1.
uniform float wet = 0.0;
uniform vec3 earth = vec3(0.50, 0.34, 0.24);
varying vec3 at;
varying vec3 eye;

void vertex() {
	at = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	float a = atan(at.z, at.x);
	float r = wide * (1.0 + 0.10 * sin(a * 3.0 + 1.0) + 0.06 * sin(a * 7.0));
	float rim = length(at.xz);
	if (rim > r) {
		discard;
	}
	vec3 d = normalize(at - eye);
	d.y = min(d.y, -0.05);
	float to_floor = depth / -d.y;
	float b = dot(at.xz, d.xz);
	float q = dot(d.xz, d.xz);
	float to_wall = (-b + sqrt(max(b * b - q * (rim * rim - r * r), 0.0))) / max(q, 0.0001);
	float t = min(to_floor, to_wall);
	vec3 p = at + d * t;
	float deep = clamp(-p.y / max(depth, 0.01), 0.0, 1.0);
	bool floor_hit = to_floor < to_wall;
	vec2 uv = floor_hit ? p.xz * 1.4 : vec2(atan(p.z, p.x) * r * 1.4, p.y * 1.4);
	vec3 c = texture(soil, uv).rgb * earth;
	c *= mix(1.0, 0.30, deep * clamp(depth * 2.6, 0.0, 1.0));
	if (floor_hit) {
		c *= mix(1.0, 0.62, smoothstep(0.55, 1.0, length(p.xz) / r));
	}
	float pool = floor_hit ? wet : 0.0;
	c = mix(c, vec3(0.045, 0.022, 0.012), pool * 0.85);
	ALBEDO = c;
	ROUGHNESS = mix(0.95, 0.12, pool);
	SPECULAR = mix(0.1, 0.5, pool);
	ALPHA = smoothstep(0.0, 0.03, r - rim);
}
