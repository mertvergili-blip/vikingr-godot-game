shader_type spatial;
render_mode cull_disabled;
// A whole person modelled in one piece: one picture for all of it.
#include "res://assets/shaders/gore.gdshaderinc"
uniform sampler2D look : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap;
uniform vec3 dye : source_color = vec3(0.0);
uniform float dyed = 0.0;
uniform bool fine = true;
// For those who borrow a body: which cloth takes the dye, and other hair.
uniform float keyed = 0.0;
uniform float wash = 0.0;
uniform vec3 mane : source_color = vec3(0.0);
uniform float maned = 0.0;
uniform float beardless = 0.0;

// The face, in millimetres from its middle: both eyes, half the size of one,
// and the mouth with half its width.
uniform float lively = 0.0;
uniform vec4 eyes = vec4(-32.0, 35.0, 32.0, 35.0);
uniform vec2 eye = vec2(13.0, 5.0);
uniform vec3 mouth = vec3(0.0, -35.0, 26.0);
uniform float blink = 0.0;
uniform float talk = 0.0;
uniform float smile = 0.0;
// Below zero the brows come down and together, above it they go up.
uniform float brow = 0.0;
uniform float scarred = 0.0;
uniform vec4 scar0 = vec4(0.0);
uniform vec4 scar1 = vec4(0.0);
uniform vec4 scar2 = vec4(0.0);
uniform vec3 jaw = vec3(0.0, -1.0, 0.0);

varying vec3 where;

void vertex() {
	where = VERTEX;
	VERTEX += jaw * COLOR.a * talk * lively * 0.004;
}

// Where the picture has to be read so that this spot of the face moves.
// z: how much of it is the inside of the mouth, w: the shadow of a lash.
vec4 stir(vec2 f) {
	vec2 s = f;
	float dark = 0.0;
	float lash = 0.0;
	for (int i = 0; i < 2; i++) {
		vec2 at = i == 0 ? eyes.xy : eyes.zw;
		vec2 d = f - at;
		float inner = clamp((i == 0 ? d.x : -d.x) / eye.x, -1.5, 1.5);
		// Brows first: the whole fold above the eye goes along.
		float fold = exp(-dot(d - vec2(0.0, 15.0), (d - vec2(0.0, 15.0)) * vec2(0.0025, 0.0120)));
		float lift = brow > 0.0 ? brow * (2.6 + inner * 0.5) : brow * (1.5 + inner * 1.5);
		s.y -= lift * fold;
		// The lid is drawn down over the eye, its skin from just above it.
		float across = d.x / (eye.x * 1.12);
		float arch = 1.0 - across * across;
		if (arch > 0.0) {
			float top = eye.y * arch * 1.05;
			float edge = mix(top, -eye.y * arch * 0.75, blink);
			if (d.y > edge && d.y < top + eye.y * 1.1 && blink > 0.02) {
				s.y = at.y + top + eye.y * 1.1 * (d.y - edge) / (top + eye.y * 1.1 - edge);
				lash = smoothstep(1.3, 0.2, d.y - edge) * blink * 0.55;
			}
			// A real smile reaches the eyes: the lower lid comes up a little.
			s.y -= max(smile, 0.0) * 1.0 * smoothstep(-eye.y * 2.6, -eye.y, d.y) * smoothstep(0.0, -eye.y * 0.8, d.y) * arch;
		}
	}
	vec2 m = f - mouth.xy;
	float q = m.x / mouth.z;
	float corner = exp(-pow(abs(q) - 0.95, 2.0) * 9.0) * exp(-m.y * m.y * 0.006);
	s.y -= smile * 5.0 * corner;
	s.x -= sign(m.x) * max(smile, 0.0) * 3.4 * corner;
	float open = talk * 6.0 * sqrt(max(1.0 - q * q * 1.35, 0.0));
	float up = open * 0.28;
	float down = open * 0.72;
	if (m.y > up) {
		s.y -= up * smoothstep(13.0, 0.0, m.y - up);
	} else if (m.y < -down) {
		s.y += down * smoothstep(34.0, 0.0, -down - m.y);
	} else if (open > 0.05) {
		dark = smoothstep(0.0, 0.7, min(up - m.y, m.y + down));
		s.y = mouth.y;
	}
	return vec4(s, dark, lash);
}

// How near this spot is to an old cut: a thin pale seam in a redder band.
vec2 seam(vec2 f, vec4 s) {
	vec2 way = s.zw - s.xy;
	float t = clamp(dot(f - s.xy, way) / dot(way, way), 0.0, 1.0);
	vec2 off = vec2(-way.y, way.x) / length(way) * sin(t * 9.0) * 0.9;
	float d = length(f - s.xy - way * t - off);
	float thick = 0.55 + 0.75 * sin(t * 3.14159);
	return vec2(smoothstep(thick, thick * 0.3, d), smoothstep(thick * 3.4, thick, d));
}

void fragment() {
	vec2 uv = UV;
	vec2 gx = dFdx(UV);
	vec2 gy = dFdy(UV);
	float inside = 0.0;
	float lash = 0.0;
	if (lively > 0.5) {
		vec2 f = (UV2 - 0.5) * 300.0;
		mat2 over = mat2(dFdx(f), dFdy(f));
		if (abs(f.x) < 72.0 && f.y < 76.0 && f.y > -96.0 && abs(determinant(over)) > 1e-5) {
			vec4 to = stir(f);
			uv += mat2(gx, gy) * (inverse(over) * (to.xy - f));
			inside = to.z;
			lash = to.w;
		}
	}
	vec3 c = textureGrad(look, uv, gx, gy).rgb;
	// Only the woad-blue wool takes another dye.
	float blue = smoothstep(0.10, 0.35, (c.b - max(c.r, c.g * 0.85)) / max(c.b, 0.004));
	float flesh = smoothstep(0.06, 0.16, c.r - c.b) * smoothstep(0.16, 0.34, c.r);
	float deep = dot(c, vec3(0.3, 0.5, 0.2));
	if (maned > 0.0) {
		float hair = COLOR.r * (1.0 - flesh * (1.0 - beardless));
		c = mix(c, mane * (beardless > 0.5 ? 0.22 + deep * 1.7 : 0.34 + deep * 5.0), hair * maned);
	}
	// Cloth keeps its own folds and wear, and only changes its colour.
	float wool = mix(COLOR.g * (1.0 - flesh) * smoothstep(0.55, 0.30, (max(c.r, c.b) - min(c.r, c.b)) / max(max(c.r, c.b), 0.004)), smoothstep(0.35, 0.6, COLOR.b), keyed);
	c = mix(c, mix(dye / max(dot(dye, vec3(0.3, 0.5, 0.2)), 0.01), vec3(1.0), 0.22) * deep * 1.05, wool * wash);
	c = mix(c, mix(dye, vec3(dot(dye, vec3(0.3, 0.6, 0.1))), 0.3) * dot(c, vec3(0.25, 0.45, 0.3)) * 4.6, blue * dyed);
	// The pictures were lit by a white studio: under the cool northern sky skin
	// needs more blood in it, and fur and linen a little warmth.
	float skin = smoothstep(0.06, 0.16, c.r - c.b) * smoothstep(0.16, 0.34, c.r);
	c *= mix(vec3(1.0, 0.92, 0.80), vec3(0.98, 0.74, 0.58), skin);
	c = mix(c * (1.0 - lash), vec3(0.085, 0.020, 0.016), inside * 0.94);
	if (scarred > 0.5) {
		vec2 f = (UV2 - 0.5) * 300.0;
		vec2 m = seam(f, scar0);
		m = scarred > 1.5 ? max(m, seam(f, scar1)) : m;
		m = scarred > 2.5 ? max(m, seam(f, scar2)) : m;
		c = mix(c, c * vec3(1.02, 0.66, 0.60), m.y * 0.75);
		c = mix(c, c * 1.25 + vec3(0.12, 0.075, 0.06), m.x * 0.85);
	}
	float gore = gore_at(where, UV);
	ALBEDO = gore_tone(c, gore);
	ROUGHNESS = mix(0.82, 0.38, gore);
	SPECULAR = 0.3;
	if (fine) {
		NORMAL_MAP = texture(relief, uv).rgb;
	}
}
