shader_type spatial;
render_mode cull_disabled;
// A whole person modelled in one piece: one picture for all of it.
#include "res://assets/shaders/gore.gdshaderinc"
uniform sampler2D look : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap;
uniform vec3 dye : source_color = vec3(0.0);
uniform float dyed = 0.0;
uniform bool fine = true;

varying vec3 where;

void vertex() {
	where = VERTEX;
}

void fragment() {
	vec3 c = texture(look, UV).rgb;
	// Only the woad-blue wool takes another dye.
	float blue = smoothstep(0.10, 0.35, (c.b - max(c.r, c.g * 0.85)) / max(c.b, 0.004));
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
