shader_type spatial;
// Blood on a blade, drawn over whatever the weapon is made of.
uniform float amount = 0.0;
// Nothing below this height: the hand and the haft stay clean.
uniform float from = 0.1;
uniform float to = 0.9;
varying vec3 at;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	at = VERTEX;
	VERTEX += NORMAL * 0.0008;
}

void fragment() {
	float up = clamp((at.y - from) / (to - from), 0.0, 1.0);
	float n = noise(vec2(at.x * 46.0 + at.z * 30.0, at.y * 11.0)) * 0.65 + noise(at.xy * 90.0) * 0.35;
	ALBEDO = vec3(0.20, 0.009, 0.006);
	ROUGHNESS = 0.28;
	SPECULAR = 0.5;
	ALPHA = step(from, at.y) * smoothstep(0.58, 0.70, amount * (0.30 + 0.34 * max(up, at.x * 5.0)) + n * 0.55) * 0.94;
}
