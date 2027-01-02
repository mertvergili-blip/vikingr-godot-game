shader_type spatial;
uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D floor_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D sand_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_n : hint_normal, filter_linear_mipmap;
uniform sampler2D dirt_n : hint_normal, filter_linear_mipmap;
uniform sampler2D rock_n : hint_normal, filter_linear_mipmap;
uniform sampler2D noise_tex : filter_linear_mipmap;
uniform sampler2D path_tex : filter_linear, repeat_disable;
uniform bool bumps = true;
uniform float path_extent = 64.0;
global uniform float wetness;
global uniform float snow;
global uniform float autumn;
varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec2 uv = wpos.xz;
	vec3 n1 = texture(noise_tex, uv * 0.012).rgb;
	vec3 n2 = texture(noise_tex, uv * 0.11).rgb;
	vec3 grass = mix(texture(grass_tex, uv * 0.33).rgb, texture(grass_tex, uv.yx * 0.071).rgb, 0.45);
	grass *= mix(vec3(0.72, 0.80, 0.66), vec3(1.12, 1.02, 0.80), smoothstep(0.3, 0.75, n1.r));
	grass = mix(grass, grass * vec3(1.45, 1.02, 0.55), autumn * (0.45 + 0.4 * n1.g));
	// Moss and fallen needles in patches, out under the trees.
	float woods = smoothstep(0.42, 0.62, n1.b * 0.75 + n2.g * 0.25) * smoothstep(34.0, 52.0, length(uv)) * smoothstep(1.6, 3.0, wpos.y);
	grass = mix(grass, texture(floor_tex, uv * 0.24).rgb * 1.15, woods * 0.8);
	vec3 dirt = texture(dirt_tex, uv * 0.28).rgb * (0.85 + 0.4 * n1.g);
	// Trodden mud: darker where it stays damp, small stones and straw in it.
	dirt *= mix(vec3(0.62, 0.56, 0.52), vec3(1.05), smoothstep(0.30, 0.62, n2.r * 0.6 + n1.b * 0.4));
	vec3 n3 = texture(noise_tex, uv * 2.3).rgb;
	dirt = mix(dirt, vec3(0.17, 0.16, 0.145) * (0.6 + 0.8 * n3.b), smoothstep(0.72, 0.78, n3.r) * 0.75);
	dirt = mix(dirt, vec3(0.34, 0.26, 0.13), smoothstep(0.74, 0.82, n3.g) * smoothstep(0.4, 0.6, n1.g) * 0.55);
	vec3 w = pow(abs(wnrm), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 rock = texture(rock_tex, wpos.zy * 0.12).rgb * w.x + texture(rock_tex, uv * 0.12).rgb * w.y + texture(rock_tex, wpos.xy * 0.12).rgb * w.z;
	vec3 sand = texture(sand_tex, uv * 0.2).rgb;

	float path = texture(path_tex, uv / (2.0 * path_extent) + 0.5).r;
	path = smoothstep(0.35, 0.65, path + (n2.g - 0.5) * 0.55);
	float steep = smoothstep(0.80, 0.66, wnrm.y + (n2.r - 0.5) * 0.2);
	float beach = 1.0 - smoothstep(0.55, 1.15, wpos.y + (n2.r - 0.5) * 0.8);
	// High up: bare dark stone in beds, snow only where it can lie, thicker
	// towards the tops and in the gullies.
	float high = smoothstep(17.0, 30.0, wpos.y + n1.g * 10.0);
	vec3 far1 = texture(noise_tex, wpos.zy * vec2(0.021, 0.034)).rgb * w.x + texture(noise_tex, wpos.xy * vec2(0.021, 0.034)).rgb * w.z + n1 * w.y;
	float beds = 0.5 + 0.5 * sin(wpos.y * 1.15 + (far1.r - 0.5) * 9.0 + wpos.x * 0.05);
	vec3 crag = rock * mix(vec3(0.50, 0.52, 0.58), vec3(0.92, 0.88, 0.82), smoothstep(0.25, 0.75, far1.g)) * mix(0.72, 1.06, beds);
	float peaks = smoothstep(36.0, 58.0, wpos.y + (far1.b - 0.5) * 44.0 + snow * 24.0) * smoothstep(0.50, 0.66, wnrm.y + (far1.r - 0.5) * 0.55 + smoothstep(35.0, 75.0, wpos.y) * 0.14);

	vec3 c = mix(grass, dirt, path);
	c = mix(c, sand, beach);
	c = mix(c, rock * 1.05, steep);
	c = mix(c, crag, max(high * 0.85, steep * smoothstep(9.0, 18.0, wpos.y)));
	c = mix(c, vec3(0.66, 0.71, 0.79), peaks);
	// Winter: deep on the meadows, trodden thin on the paths, gone by the fire.
	float lying = smoothstep(0.0, 0.45, snow * 1.55 - n2.r * 0.5 - path * 1.05 - 0.05) * smoothstep(0.55, 0.8, wnrm.y)
		* smoothstep(0.15, 0.6, wpos.y) * smoothstep(2.6, 5.0, length(uv) + n2.g * 2.0);
	c = mix(c, mix(vec3(0.47, 0.52, 0.60), vec3(0.60, 0.63, 0.68), smoothstep(0.25, 0.7, n2.g * 0.6 + n1.r * 0.4)), lying);
	// Rain darkens the ground and gathers in the trodden paths.
	float puddle = wetness * smoothstep(0.96, 0.995, wnrm.y) * smoothstep(0.42, 0.62, n2.b + path * 0.22);
	float wet = max(1.0 - smoothstep(0.02, 0.3, wpos.y), max(wetness * 0.45, puddle));
	ALBEDO = c * mix(1.0, 0.5, wet);
	// Small bumps, fading out before they turn to noise in the distance.
	if (bumps) {
	vec2 bump = mix(texture(grass_n, uv * 0.33).xy, texture(dirt_n, uv * 0.28).xy, max(path, beach)) * 2.0 - 1.0;
	bump = mix(bump, texture(rock_n, uv * 0.12).xy * 2.0 - 1.0, steep);
	bump *= (1.0 - lying * 0.75) * (1.0 - smoothstep(18.0, 60.0, length(wpos - CAMERA_POSITION_WORLD))) * (1.0 - puddle) * 0.75;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wnrm + vec3(bump.x, 0.0, -bump.y)), 0.0)).xyz);
	}
	ROUGHNESS = mix(0.95, mix(0.35, 0.08, puddle), wet);
	SPECULAR = mix(0.15, 0.5, wet);
}
