shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D noise_tex : filter_linear_mipmap;
uniform vec3 top : source_color = vec3(0.25, 0.42, 0.62);
uniform vec3 horizon : source_color = vec3(0.7, 0.76, 0.8);
uniform vec3 sun_color : source_color = vec3(1.0, 0.9, 0.7);
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform float night = 0.0;
varying vec3 dir;

void vertex() { dir = VERTEX; }

void fragment() {
	vec3 d = normalize(dir);
	float h = max(d.y, 0.0);
	vec3 c = mix(horizon, top, pow(h, 0.55));
	float s = max(dot(d, sun_dir), 0.0);
	c += sun_color * (pow(s, 12.0) * 0.22 * (1.0 - night) + smoothstep(0.9992, 0.9996, s) * 1.5);
	vec2 uv = d.xz / (h + 0.18);
	float n = texture(noise_tex, uv * 0.09 + TIME * 0.0008).r * 0.65 + texture(noise_tex, uv * 0.27 + TIME * 0.0015).g * 0.35;
	float cl = smoothstep(0.47, 0.72, n) * smoothstep(0.02, 0.25, h);
	vec3 cc = mix(horizon * 1.12 + sun_color * 0.14 * (1.0 - night), horizon * 0.72, smoothstep(0.55, 0.85, n));
	c = mix(c, cc, cl * 0.85);
	float st = step(0.9975, fract(sin(dot(floor(d * 220.0), vec3(12.9, 78.2, 37.7))) * 43758.5));
	c += st * night * (1.0 - cl) * smoothstep(0.05, 0.3, h) * 0.8;
	ALBEDO = c;
}
