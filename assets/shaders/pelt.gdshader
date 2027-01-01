shader_type spatial;
render_mode cull_disabled;
// Shaggy animal hair cut out of the strand picture.
uniform sampler2D strands : filter_linear_mipmap, repeat_disable;
varying vec3 tone;

void vertex() {
	tone = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec4 s = texture(strands, UV);
	ALBEDO = tone * (0.55 + 0.85 * s.r);
	float mip = log2(max(length(fwidth(UV)) * 256.0, 1.0));
	ALPHA = clamp(s.a * (1.0 + mip * 0.55), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.38;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}

void light() {
	float d = clamp(dot(NORMAL, LIGHT) * 0.6 + 0.4, 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
}
