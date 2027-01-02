shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D noise_tex : filter_linear_mipmap;
uniform vec3 top : source_color = vec3(0.25, 0.42, 0.62);
uniform vec3 horizon : source_color = vec3(0.7, 0.76, 0.8);
uniform vec3 sun_color : source_color = vec3(1.0, 0.9, 0.7);
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform float night = 0.0;
uniform float ranges = 1.0;
global uniform float snow;
varying vec3 dir;

float crest(float a, float k, float shift) {
	// Whole numbers of turns, so that the two ends of the circle meet.
	float u = a * k;
	return textureLod(noise_tex, vec2(u, shift), 4.0).r * 0.62 + textureLod(noise_tex, vec2(u * 3.0, shift + 0.31), 3.0).g * 0.27 + textureLod(noise_tex, vec2(u * 9.0, shift + 0.67), 2.0).b * 0.11;
}

void vertex() { dir = VERTEX; }

void fragment() {
	vec3 d = normalize(dir);
	float h = max(d.y, 0.0);
	vec3 c = mix(horizon, top, pow(h, 0.55));
	float s = max(dot(d, sun_dir), 0.0);
	c += sun_color * (pow(s, 12.0) * 0.22 * (1.0 - night) + smoothstep(0.9995, 0.9997, s) * 1.5);
	vec2 uv = d.xz / (h + 0.18);
	float n = texture(noise_tex, uv * 0.09 + TIME * 0.0008).r * 0.65 + texture(noise_tex, uv * 0.27 + TIME * 0.0015).g * 0.35;
	float cl = smoothstep(0.47, 0.72, n) * smoothstep(0.02, 0.25, h);
	vec3 cc = mix(horizon * 1.12 + sun_color * 0.14 * (1.0 - night), horizon * 0.72, smoothstep(0.55, 0.85, n));
	c = mix(c, cc, cl * 0.85);
	float st = step(0.9975, fract(sin(dot(floor(d * 220.0), vec3(12.9, 78.2, 37.7))) * 43758.5));
	c += st * night * (1.0 - cl) * smoothstep(0.05, 0.3, h) * 0.8;
	if (d.y < 0.30 && d.y > -0.06 && ranges > 0.0) {
		float a = atan(d.x, d.z) / 6.2831853 + 0.5;
		// The fjord opens to the south; there the land lies low.
		float sea = smoothstep(0.80, 0.97, d.z / max(length(d.xz), 0.001));
		for (int i = 0; i < 3; i++) {
			float k = float(i);
			float top_y = (crest(a, 2.0 + k, 0.13 + k * 0.29) - 0.40) * (0.55 - 0.09 * k) * ranges + 0.040 - 0.008 * k;
			top_y = mix(top_y, top_y * 0.22, sea);
			float under = top_y - d.y;
			if (under > -0.0015) {
				// Light falls across the flanks; snow lies along the tops.
				float flank = textureLod(noise_tex, vec2(a * (14.0 - 2.0 * k) + d.y * 1.6, d.y * 2.2 + k * 0.4), 0.0).g;
				float face = textureLod(noise_tex, vec2(a * 6.0 - d.y * 1.1, k * 0.23 + d.y * 0.7), 1.0).r;
				float lie = smoothstep(0.050 + 0.05 * flank, 0.0, under - snow * 0.08) * smoothstep(0.34, 0.50, face + 0.25 * flank);
				vec3 stone = mix(vec3(0.16, 0.19, 0.25), vec3(0.33, 0.34, 0.36), smoothstep(0.35, 0.65, flank));
				vec3 land = mix(stone, vec3(0.74, 0.79, 0.87) * mix(0.72, 1.0, smoothstep(0.4, 0.6, flank)), lie);
				land *= dot(horizon, vec3(0.3, 0.5, 0.2)) * 1.25;
				float air = 0.50 + 0.16 * (2.0 - k) + 0.10 * smoothstep(0.10, 0.0, d.y);
				c = mix(c, mix(land, mix(horizon, top, 0.18), air), smoothstep(-0.0015, 0.0015, under));
			}
		}
	}
	ALBEDO = c;
}
