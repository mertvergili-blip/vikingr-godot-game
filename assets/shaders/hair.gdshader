shader_type spatial;
render_mode cull_disabled;
// Locks of hair, beard and fur cut out of a strand picture. UV2.x: looseness.
uniform sampler2D strands : filter_linear_mipmap, repeat_disable;
uniform vec3 pull = vec3(0.0);
varying vec3 tone;

void vertex() {
	tone = pow(COLOR.rgb, vec3(2.2));
	tone = mix(tone, vec3(dot(tone, vec3(0.3, 0.6, 0.1))), 0.32);
	float loose = UV2.x;
	VERTEX += pull * loose * loose * 0.6;
	VERTEX.x += loose * loose * 0.01 * sin(TIME * 2.3 + VERTEX.y * 9.0);
}

void fragment() {
	vec4 s = texture(strands, UV);
	ALBEDO = tone * vec3(1.12, 1.0, 0.86) * (0.42 + 1.05 * s.r);
	// Far off, thin strands would vanish from the small mips: let them thicken.
	float mip = log2(max(length(fwidth(UV)) * 256.0, 1.0));
	ALPHA = clamp(s.a * (1.0 + mip * 0.55), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.38;
	ROUGHNESS = 0.75;
	SPECULAR = 0.15;
	// Both sides of a lock take the light of the side that faces it.
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}

void light() {
	float d = clamp(dot(NORMAL, LIGHT) * 0.65 + 0.35, 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
	// A band of sheen across the strands.
	vec3 h = normalize(LIGHT + VIEW);
	float up = dot(h, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz) - NORMAL * 0.25);
	SPECULAR_LIGHT += pow(sqrt(max(1.0 - up * up, 0.0)), 60.0) * d * 0.55 * ALBEDO * ATTENUATION * LIGHT_COLOR;
}
