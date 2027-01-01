shader_type spatial;
render_mode specular_disabled;
// A blanket lying on a roof: grows out of noise as the winter deepens.
uniform sampler2D noise_tex : filter_linear_mipmap;
global uniform float snow;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = texture(noise_tex, wpos.xz * 0.13).r * 0.6 + texture(noise_tex, wpos.zx * 0.5).g * 0.4;
	ALBEDO = mix(vec3(0.42, 0.48, 0.58), vec3(0.62, 0.65, 0.70), n);
	ROUGHNESS = 0.9;
	ALPHA = step(0.18 + n * 0.75, snow * 1.05);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
