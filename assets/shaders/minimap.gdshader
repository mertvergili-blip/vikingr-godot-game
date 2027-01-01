shader_type canvas_item;
// A round or square window onto the drawn map of the fjord.
uniform sampler2D land : filter_linear;
uniform vec2 middle = vec2(0.5);
uniform float span = 0.25;
uniform float rounded = 1.0;
uniform float winter = 0.0;

void fragment() {
	vec2 p = UV - 0.5;
	vec2 at = middle + p * span;
	vec4 c = texture(land, at);
	// Alpha holds how much snow would lie there.
	vec3 col = mix(c.rgb, vec3(0.86, 0.88, 0.90), winter * c.a * 0.8);
	if (at.x < 0.0 || at.y < 0.0 || at.x > 1.0 || at.y > 1.0) {
		col = vec3(0.36, 0.33, 0.27);
	}
	float r = length(p) * 2.0;
	float rim = mix(max(abs(p.x), abs(p.y)) * 2.0, r, rounded);
	col *= 1.0 - 0.45 * smoothstep(0.72, 1.0, rim);
	COLOR = vec4(col, 0.94 * (1.0 - smoothstep(0.985, 1.0, rim)));
}
