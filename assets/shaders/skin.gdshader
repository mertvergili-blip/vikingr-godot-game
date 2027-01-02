shader_type spatial;
// Living skin: light bleeds softly and a little red past the edge of shadow.
// UV: how far a spot follows the jaw and the smile. Eyes carry UV2.y = 1, the
// colour of the iris in UV2.x and the place on the ball in UV.
#include "res://assets/shaders/gore.gdshaderinc"
uniform float blink = 0.0;
uniform float talk = 0.0;
uniform float smile = 0.0;
varying vec3 tone;
varying vec2 spot;
varying vec2 eye;
varying vec3 where;

void vertex() {
	tone = pow(COLOR.rgb, vec3(2.2));
	spot = UV;
	eye = UV2;
	where = VERTEX;
	if (UV2.y < 0.5) {
		VERTEX += TANGENT * (UV.y * smile * 0.006 - UV.x * talk * 0.011);
	}
}

void fragment() {
	float wet = 0.0;
	vec3 c = tone;
	if (eye.y > 0.5) {
		float across = 1.0 - pow(abs(spot.x + 0.05) / 0.92, 2.0);
		float top = mix(0.27 - smile * 0.07, -0.30, blink) * across - 0.01;
		float low = (-0.33 + smile * 0.10) * across;
		float edge = fwidth(spot.y) + 0.02;
		wet = smoothstep(low - edge, low + edge, spot.y) * (1.0 - smoothstep(top - edge, top + edge, spot.y)) * step(0.0, across);
		vec2 gaze = spot - vec2(-0.03, -0.01);
		float r = length(gaze);
		vec3 iris = mix(vec3(0.10, 0.23, 0.33), vec3(0.16, 0.085, 0.03), smoothstep(0.55, 0.75, eye.x));
		iris = mix(iris, vec3(0.11, 0.19, 0.10), smoothstep(0.35, 0.4, eye.x) * (1.0 - smoothstep(0.5, 0.55, eye.x)));
		iris *= 0.7 + 1.1 * smoothstep(0.16, 0.34, r) * (0.8 + 0.2 * sin(atan(gaze.y, gaze.x) * 18.0));
		vec3 ball = mix(vec3(0.62, 0.57, 0.53), vec3(0.50, 0.33, 0.29), smoothstep(0.55, 0.95, abs(spot.x)));
		ball = mix(iris, ball, smoothstep(0.42, 0.47, r));
		ball = mix(vec3(0.006), ball, smoothstep(0.15, 0.20, r));
		// The upper lid throws a shadow over the ball.
		ball *= mix(0.45, 1.0, smoothstep(0.0, 0.30, top - spot.y));
		float lash = 1.0 - smoothstep(0.02, 0.13, abs(spot.y - top - 0.05));
		c = mix(c, vec3(0.03, 0.018, 0.012), lash * 0.85 * step(0.0, across));
		c = mix(c, ball, wet);
	}
	float gore = gore_at(where, where.xy * 0.4 + where.z) * (1.0 - wet);
	ALBEDO = gore_tone(c, gore);
	ROUGHNESS = mix(0.52, 0.06, wet);
	SPECULAR = mix(0.30, 0.65, wet);
	METALLIC = 0.0;
	AO = mix(1.0, 0.99, wet);
}

void light() {
	float d = dot(NORMAL, LIGHT);
	vec3 wrap = clamp((vec3(d) + vec3(0.30, 0.20, 0.15)) / vec3(1.30, 1.20, 1.15), 0.0, 1.0);
	DIFFUSE_LIGHT += wrap * wrap * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float gloss = step(ROUGHNESS, 0.3);
	float s = pow(clamp(dot(NORMAL, h), 0.0, 1.0), mix(22.0, 300.0, gloss));
	SPECULAR_LIGHT += s * step(0.0, d) * ATTENUATION * LIGHT_COLOR * mix(0.035, 1.5, gloss);
}
