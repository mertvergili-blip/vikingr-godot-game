shader_type spatial;
// A painted shield from its picture: the red paint takes any other colour.
uniform sampler2D look : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 paint = vec3(1.0, 0.0, 0.0);
uniform float painted = 0.0;

void fragment() {
	vec3 c = texture(look, UV).rgb;
	float red = smoothstep(0.35, 0.62, (c.r - max(c.g, c.b)) / max(c.r, 0.004)) * step(length(UV - 0.5), 0.462);
	float left = smoothstep(0.24, 0.45, (c.r - max(c.g, c.b)) / max(c.r, 0.004)) * step(length(UV - 0.5), 0.462) * painted;
	float shade = dot(c, vec3(0.6, 0.25, 0.15));
	vec3 dye = paint / max(max(paint.r, paint.g), max(paint.b, 1.0));
	dye = pow(mix(dye, vec3(dot(dye, vec3(0.3, 0.6, 0.1))), 0.34), vec3(1.4));
	// Half-red edges of the paint would keep a red glow under another colour.
	c = mix(c, dye * shade * 1.6, left * 0.8);
	c *= vec3(1.22, 1.04, 0.84);
	ALBEDO = mix(c, dye * shade * 1.6, red * painted);
	float iron = 1.0 - smoothstep(0.05, 0.16, max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b)));
	METALLIC = iron * 0.35;
	ROUGHNESS = mix(0.8, 0.5, iron);
	SPECULAR = 0.35;
}
