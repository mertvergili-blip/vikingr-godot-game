shader_type spatial;
render_mode cull_disabled;
// Fur, mane and mouth of an animal modelled in one piece.
#include "res://assets/shaders/gore.gdshaderinc"
uniform sampler2D look : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint = vec3(1.0);
// Wolves' eyes throw back what little light there is.
uniform float glow = 0.0;
// Winter coat: the fur goes white, eyes and ear tips stay dark.
uniform float frost = 0.0;
// Skinning: how far the hide is off, from the belly up. Head and shanks keep
// theirs. x: knee height, y: height of the back, z: where the neck begins.
uniform float flayed = 0.0;
uniform vec3 trunk = vec3(0.0, 1.0, 0.0);
// And how much of the meat has been taken off the bones.
uniform float stripped = 0.0;
// From where to where the ribs are laid bare.
uniform vec2 open = vec2(0.0);
uniform vec3 meat = vec3(0.185, 0.026, 0.010);
// A shorn sheep: fleece cut away from the belly up.
uniform float shorn = 0.0;
// A fox: red above, white below, dark stockings and a white tip to the tail.
uniform float russet = 0.0;
varying vec3 at;

void vertex() {
	at = VERTEX;
	if (shorn > 0.0) {
		// The fleece was most of its girth.
		float off = smoothstep(0.0, 0.12, shorn * 1.3 - (at.y - trunk.x) / (trunk.y - trunk.x)) * smoothstep(trunk.x, trunk.x + 0.06, at.y) * smoothstep(trunk.z - 0.05, trunk.z + 0.10, at.z);
		VERTEX -= NORMAL * 0.045 * off;
	}
}

void fragment() {
	vec3 c = texture(look, UV).rgb * tint;
	float l = dot(c, vec3(0.3, 0.6, 0.1));
	c = mix(c, vec3(0.44, 0.43, 0.41) + 0.8 * l, frost * smoothstep(0.025, 0.11, l));
	if (russet > 0.0) {
		vec3 red = vec3(0.37, 0.145, 0.052) * (0.35 + 2.3 * l);
		float low = smoothstep(0.58, 0.40, at.y + (at.z + 0.3) * 0.12);
		red = mix(red, vec3(0.40, 0.36, 0.31) * (0.35 + 1.5 * l), max(low * 0.85, smoothstep(0.80, 0.92, at.z)));
		red = mix(red, vec3(0.035, 0.028, 0.026) + 0.25 * l, smoothstep(0.38, 0.24, at.y) * step(at.z, 0.45));
		c = mix(c, red, russet * smoothstep(0.012, 0.05, l));
	}
	// Seen from within, the head is a mouth.
	float maw = FRONT_FACING ? 0.0 : COLOR.r;
	c = mix(c, vec3(0.16, 0.022, 0.018), maw);
	float rough = mix(0.9, 0.45, maw);
	if (flayed > 0.0) {
		float n = gore_noise(at.zy * 9.0 + at.x * 5.0) * 0.7 + gore_noise(at.zy * 31.0) * 0.3;
		float up = (at.y - trunk.x) / (trunk.y - trunk.x);
		// The cut round the neck is ragged, and so is the one above each knee.
		float front = min(flayed * 1.25 - up, min(up * 4.0, (at.z - trunk.z) * 5.0) + 0.06) + (n - 0.5) * 0.22;
		if (front > 0.0) {
			if (min(at.z - open.x, open.y - at.z) + (n - 0.5) * 0.12 > 0.0 && n * 0.6 + up * 0.35 < stripped * 1.2) {
				discard;
			}
			// Lean meat in strands, silver skin and fat over it.
			float strand = gore_noise(vec2(at.y * 75.0 + at.x * 40.0, at.z * 22.0 + at.y * 20.0));
			float fat = smoothstep(0.46, 0.74, gore_noise(at.zy * vec2(9.0, 15.0) + 3.0) * 0.65 + strand * 0.35);
			vec3 lean = meat * mix(0.62, 1.35, strand);
			c = mix(lean, vec3(0.46, 0.25, 0.19), fat * 0.5);
			// The pale inner side where the hide still hangs on.
			c = mix(vec3(0.55, 0.38, 0.31), c, smoothstep(0.0, 0.05, front));
			rough = 0.42;
			if (!FRONT_FACING) {
				c = meat * 0.35;
			}
		}
	}
	if (shorn > 0.0) {
		float n = gore_noise(at.zy * 14.0 + at.x * 9.0);
		float off = smoothstep(0.0, 0.06, shorn * 1.3 - (at.y - trunk.x) / (trunk.y - trunk.x) + (n - 0.5) * 0.18) * step(trunk.z, at.z) * step(trunk.x, at.y);
		// Short, pale and ridged by the shears.
		float ridge = 0.5 + 0.5 * sin(at.y * 130.0 + n * 3.0);
		c = mix(c, vec3(0.60, 0.50, 0.42) * mix(0.86, 1.04, ridge), off * 0.88);
	}
	float gore = gore_at(at, UV);
	ALBEDO = gore_tone(c, gore);
	ROUGHNESS = mix(rough, 0.35, gore);
	SPECULAR = 0.25;
	EMISSION = vec3(0.95, 0.68, 0.16) * glow * (1.0 - russet) * smoothstep(0.35, 0.6, c.r) * smoothstep(0.10, 0.04, c.b);
}
