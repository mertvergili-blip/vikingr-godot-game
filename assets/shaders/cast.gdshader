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

varying vec3 where;

void vertex() {
	where = VERTEX;
}

void fragment() {
	vec3 c = texture(look, UV).rgb;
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
	float gore = gore_at(where, UV);
	ALBEDO = gore_tone(c, gore);
	ROUGHNESS = mix(0.82, 0.38, gore);
	SPECULAR = 0.3;
	if (fine) {
		NORMAL_MAP = texture(relief, UV).rgb;
	}
}
