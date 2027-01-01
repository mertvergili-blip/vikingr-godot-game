shader_type spatial;
render_mode cull_disabled;
// Fur, mane and mouth of an animal modelled in one piece.
uniform sampler2D look : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint = vec3(1.0);
// Wolves' eyes throw back what little light there is.
uniform float glow = 0.0;
// Winter coat: the fur goes white, eyes and ear tips stay dark.
uniform float frost = 0.0;
varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 c = texture(look, UV).rgb * tint;
	float l = dot(c, vec3(0.3, 0.6, 0.1));
	c = mix(c, vec3(0.44, 0.43, 0.41) + 0.8 * l, frost * smoothstep(0.025, 0.11, l));
	// Seen from within, the head is a mouth.
	float maw = FRONT_FACING ? 0.0 : COLOR.r;
	ALBEDO = mix(c, vec3(0.16, 0.022, 0.018), maw);
	ROUGHNESS = mix(0.9, 0.45, maw);
	SPECULAR = 0.25;
	EMISSION = vec3(0.95, 0.68, 0.16) * glow * smoothstep(0.35, 0.6, c.r) * smoothstep(0.10, 0.04, c.b);
}
