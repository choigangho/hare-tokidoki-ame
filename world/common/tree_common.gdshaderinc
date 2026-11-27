// Foliage for cedar / broadleaf instances. Per-instance variation via INSTANCE_CUSTOM:
// r = hue shift, g = brightness, b = autumn-ness (broadleaf only), a = sway phase.
uniform vec3 base_col : source_color = vec3(0.16, 0.24, 0.14);
uniform vec3 autumn_a : source_color = vec3(0.52, 0.24, 0.10);
uniform vec3 autumn_b : source_color = vec3(0.58, 0.46, 0.18);
uniform float season_autumn = 0.0;   // 0..1
uniform float season_winter = 0.0;   // snow dusting on top faces
uniform float wind = 0.35;
uniform float is_broadleaf = 0.0;
#ifdef CARDS
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap, repeat_disable;
#endif

varying vec4 custom;
varying vec3 wpos;
varying vec3 wnrm;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float vnoise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
	           mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}

void vertex() {
	custom = INSTANCE_CUSTOM;
	float h = max(VERTEX.y, 0.0);
	float sw = sin(TIME * 0.9 + custom.a * 6.28) * 0.5 + sin(TIME * 2.3 + custom.a * 17.0) * 0.15;
	VERTEX.x += sw * wind * h * 0.012;
	VERTEX.z += cos(TIME * 0.7 + custom.a * 4.0) * wind * h * 0.008;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float n = vnoise(wpos * 1.7) * 0.6 + vnoise(wpos * 5.0) * 0.4;
	vec3 c = base_col * (0.75 + 0.5 * custom.g);
	c = mix(c, c * vec3(1.1, 0.95, 0.85), custom.r);
	float aut = season_autumn * smoothstep(0.45, 0.85, custom.b) * is_broadleaf;
	c = mix(c, mix(autumn_a, autumn_b, custom.r), aut);
	c *= 0.7 + 0.55 * n;
#ifdef CARDS
	vec4 tx = texture(leaf_tex, UV);
	c *= tx.rgb * 1.25;
	ALPHA = tx.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
#endif
	// clumps catch light on the outside, darker inside
	float snow = season_winter * smoothstep(0.35, 0.8, wnrm.y) * smoothstep(0.4, 0.7, n);
	c = mix(c, vec3(0.9, 0.92, 0.95), snow);
	ALBEDO = c;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
	BACKLIGHT = vec3(0.25, 0.3, 0.12) * (1.0 - snow);
	// break up the faceted silhouette shading
	NORMAL_MAP = normalize(vec3((vnoise(wpos * 3.1) - 0.5) * 1.6, (vnoise(wpos * 3.3 + 7.0) - 0.5) * 1.6, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
}
