// Blood on cloth, skin and hide: up to four spots, each a place in the model's
// own space and how far it reaches from there.
uniform vec4 gore_0 = vec4(0.0);
uniform vec4 gore_1 = vec4(0.0);
uniform vec4 gore_2 = vec4(0.0);
uniform vec4 gore_3 = vec4(0.0);

float gore_hash(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

float gore_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(gore_hash(i), gore_hash(i + vec2(1.0, 0.0)), f.x), mix(gore_hash(i + vec2(0.0, 1.0)), gore_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float gore_spot(vec3 p, vec4 s) {
	return s.w > 0.0 ? 1.0 - distance(p, s.xyz) / s.w : 0.0;
}

// How bloody this place is: soaked in the middle, flecked towards the rim.
float gore_at(vec3 p, vec2 uv) {
	if (gore_0.w + gore_1.w + gore_2.w + gore_3.w <= 0.0) {
		return 0.0;
	}
	float k = max(max(gore_spot(p, gore_0), gore_spot(p, gore_1)), max(gore_spot(p, gore_2), gore_spot(p, gore_3)));
	if (k <= 0.0) {
		return 0.0;
	}
	float n = gore_noise(uv * 55.0) * 0.6 + gore_noise(uv * 140.0) * 0.4;
	return smoothstep(0.58, 0.82, min(k, 0.62) * 0.72 + n * 0.62) * 0.9;
}

vec3 gore_tone(vec3 c, float k) {
	return mix(c, vec3(0.075, 0.005, 0.004) + c * vec3(0.20, 0.02, 0.02), k);
}
