shader_type sky;
// Never seen directly: gives ambient light and reflections their direction.
uniform vec3 top : source_color = vec3(0.25, 0.42, 0.62);
uniform vec3 horizon : source_color = vec3(0.7, 0.76, 0.8);
uniform vec3 sun_color : source_color = vec3(1.0, 0.9, 0.7);
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform float night = 0.0;

void sky() {
	float h = EYEDIR.y;
	vec3 c = mix(horizon, top * 1.25, pow(max(h, 0.0), 0.55));
	c += sun_color * pow(max(dot(EYEDIR, sun_dir), 0.0), 6.0) * 0.5 * (1.0 - night * 0.8);
	// Light thrown back by grass and earth.
	vec3 earth = horizon * vec3(0.36, 0.33, 0.24);
	COLOR = mix(c, earth, smoothstep(0.02, -0.25, h));
}
