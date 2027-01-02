shader_type spatial;
render_mode cull_disabled;
// Everything worn, in one draw. UV2.x: how loosely it hangs. UV2.y: what it is
// made of: 0 wool, 1 embroidered band, 2 leather, 3 steel, 4 leg wraps, 5 brass,
// 6 quilted leather, 7 ring mail, 8 pelt.
#include "res://assets/shaders/gore.gdshaderinc"
uniform sampler2D weave : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D pelt : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 pull = vec3(0.0);
uniform bool fine = true;
varying vec3 tone;
varying vec3 rest;
varying vec3 where;

void vertex() {
	tone = pow(COLOR.rgb, vec3(2.2));
	rest = vec3(UV, UV2.y);
	where = VERTEX;
	float loose = UV2.x;
	VERTEX += pull * loose * loose;
	VERTEX.z -= loose * loose * (0.02 + 0.02 * sin(TIME * 2.1 + VERTEX.x * 5.0 - loose * 4.0));
	VERTEX.x += loose * loose * 0.018 * sin(TIME * 1.7 + loose * 5.0);
}

void fragment() {
	int kind = int(rest.z + 0.5);
	vec3 c = tone;
	float rough = 0.95;
	float metal = 0.0;
	float shine = 0.2;
	float height = 0.0;
	float n = texture(noise_tex, UV * 0.35).r;
	if (kind == 0 || kind == 4) {
		// Plant dyes are never loud.
		c = mix(c, vec3(dot(c, vec3(0.3, 0.6, 0.1))), 0.34);
		float w = texture(weave, UV * 2.2).g;
		c *= (0.95 + 1.9 * w) * mix(0.86, 1.12, n);
		height = w * 0.5;
		if (kind == 4) {
			// Bands wound around the calf.
			float band = fract(UV.y * 5.2 + UV.x * 0.55);
			float edge = smoothstep(0.0, 0.14, band);
			c *= mix(0.42, 1.0, edge) * mix(1.08, 0.88, band);
			height += edge * 0.9;
		}
	} else if (kind == 1) {
		// Tablet weave: diamonds between two borders, thread by thread.
		vec2 g = vec2(UV.x * 9.0, UV.y);
		float d = abs(fract(g.x) - 0.5) + abs(g.y - 0.5) * 0.9;
		float mark = smoothstep(0.30, 0.34, d) - smoothstep(0.44, 0.48, d) + smoothstep(0.14, 0.10, d);
		float border = smoothstep(0.84, 0.88, abs(g.y * 2.0 - 1.0));
		c *= mix(0.38, 1.25, clamp(mark + border, 0.0, 1.0));
		height = mark;
		rough = 0.8;
	} else if (kind == 2) {
		c *= mix(1.0, 1.9, n);
		// A row of pale stitches along both edges.
		float e = abs(UV.y * 2.0 - 1.0);
		float stitch = smoothstep(0.66, 0.70, e) * (1.0 - smoothstep(0.78, 0.82, e)) * step(0.4, fract(UV.x * 26.0));
		c = mix(c, vec3(0.42, 0.33, 0.20), stitch * 0.8);
		height = stitch + n * 0.6;
		rough = mix(0.62, 0.8, n);
		shine = 0.25;
	} else if (kind == 6) {
		// Diamonds sewn into thick leather, a stud where the seams cross.
		vec2 g = vec2(UV.x + UV.y * 0.8, UV.x - UV.y * 0.8) * 4.6;
		vec2 f = abs(fract(g) - 0.5);
		float seam = smoothstep(0.38, 0.5, max(f.x, f.y));
		float stud = smoothstep(0.17, 0.11, length(0.5 - f));
		c *= mix(1.25, 2.3, n) * mix(1.1, 0.45, seam);
		height = (1.0 - seam) * 2.2 + n * 0.5 + stud * 2.5;
		rough = mix(0.55, 0.75, n);
		shine = 0.35;
		c = mix(c, vec3(0.50, 0.34, 0.15), stud * 0.8);
		metal = stud * 0.4;
	} else if (kind == 7) {
		// Rows of linked rings.
		vec2 g = UV * vec2(17.0, 20.0);
		g.x += 0.5 * mod(floor(g.y), 2.0);
		float r = length((fract(g) - 0.5) * vec2(1.0, 1.15));
		float ring = smoothstep(0.50, 0.42, r) * smoothstep(0.20, 0.28, r);
		c *= mix(0.16, 1.15, ring);
		height = ring * 1.4;
		rough = 0.42;
		metal = 0.75 * ring;
		shine = 0.5;
	} else if (kind == 8) {
		float f = texture(pelt, UV).g;
		c *= 0.35 + 2.4 * f;
		height = f * 2.0;
		rough = 1.0;
		shine = 0.05;
	} else {
		// Hammered metal.
		float dent = texture(noise_tex, UV * 1.3).g;
		c *= mix(0.75, 1.2, dent);
		rough = mix(0.28, 0.5, dent);
		metal = 0.85;
		shine = 0.5;
		height = dent * 1.6;
	}
	if (fine) {
		// Raise the threads and stitches without a map: slope of their height.
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec3 r1 = cross(dy, NORMAL);
		vec3 r2 = cross(NORMAL, dx);
		float det = dot(dx, r1);
		vec3 slope = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
		NORMAL = normalize(abs(det) * NORMAL - slope * 0.0016);
	}
	float gore = gore_at(where, UV * 0.25);
	ALBEDO = gore_tone(c, gore);
	ROUGHNESS = mix(rough, 0.4, gore);
	METALLIC = metal;
	SPECULAR = shine;
	// A thin edge of sky light lifts people off a dark background.
	RIM = kind == 0 ? 0.35 : 0.15;
	RIM_TINT = 0.7;
}
