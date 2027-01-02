shader_type spatial;
render_mode cull_disabled;
// A skin laid out with its inner side up, ragged at the edges, fur showing
// round the rim and where a corner turns over.
uniform sampler2D fur : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 coat : source_color = vec3(0.42, 0.27, 0.16);
uniform float bloody = 1.0;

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
	float n = noise(UV * 7.0) * 0.6 + noise(UV * 21.0) * 0.4;
	// Four legs pull the corners out.
	float a = atan(p.y, p.x);
	float shape = 0.80 + 0.16 * pow(abs(sin(2.0 * a)), 3.0);
	float rim = shape - length(p * vec2(0.92, 1.0)) + (n - 0.5) * 0.14;
	if (rim < 0.0) {
		discard;
	}
	vec3 inner = mix(vec3(0.42, 0.27, 0.21), vec3(0.56, 0.41, 0.33), n);
	inner = mix(inner, vec3(0.16, 0.018, 0.012), bloody * smoothstep(0.50, 0.72, noise(UV * 5.0 + 9.0) * 0.6 + noise(UV * 17.0) * 0.4) * 0.8);
	vec3 hair = coat * (0.4 + 1.6 * texture(fur, UV * 4.0).g);
	float k = smoothstep(0.03, 0.09, rim);
	ALBEDO = FRONT_FACING ? mix(hair, inner, k) : hair;
	ROUGHNESS = mix(0.95, 0.5, k);
	SPECULAR = 0.3;
}
