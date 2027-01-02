shader_type spatial;
render_mode cull_disabled;
// Blood spreading over the ground: a ragged edge that creeps outwards, wet and
// bright at first, then dark and dull.
uniform float grown = 0.0;
uniform float dry = 0.0;
uniform float fade = 1.0;
uniform float seed = 0.0;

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

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float n = noise(p * 3.2 + seed) * 0.55 + noise(p * 8.0 + seed) * 0.30 + noise(p * 21.0) * 0.15;
	float r = length(p) / max(grown, 0.02);
	float edge = 1.0 - r - (n - 0.35) * 0.75;
	float a = smoothstep(0.0, 0.10, edge);
	float deep = smoothstep(0.05, 0.45, edge);
	ALBEDO = mix(mix(vec3(0.15, 0.010, 0.002), vec3(0.075, 0.005, 0.001), deep), vec3(0.045, 0.012, 0.007), dry * 0.8);
	ROUGHNESS = mix(0.42, 0.9, dry);
	SPECULAR = mix(0.22, 0.05, dry);
	ALPHA = a * mix(0.82, 0.97, deep) * fade;
}
