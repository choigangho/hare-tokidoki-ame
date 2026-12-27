shader_type spatial;
// 톱니로 맞물린 놀이 매트. 1m 판이 두 색으로 번갈아 깔린다.
uniform vec3 one : source_color = vec3(.10, .47, .22);
uniform vec3 two : source_color = vec3(.93, .47, .13);
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 at;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	TANGENT = vec3(1., 0., 0.);
	BINORMAL = vec3(0., 0., 1.);
}

void fragment() {
	vec2 p = at.xz;
	vec2 tooth = .016 * vec2(sign(sin(p.y * 62.83)), sign(sin(p.x * 62.83)));
	vec2 q = p + tooth;
	vec2 cell = floor(q);
	vec2 f = abs(fract(q + .5) - .5);
	float seam = 1. - smoothstep(.0015, .004 + fwidth(p.x), min(f.x, f.y));
	float pick = mod(cell.x + cell.y, 2.);
	float h = hash(cell);
	// 많이 밟은 자리는 색이 뜨고 때가 낀다.
	float worn = texture(grain, p * .13).r * texture(grain, p * .9).r;
	vec3 tint = mix(one, two, pick) * (.9 + .16 * h) * mix(.72, 1.14, smoothstep(.78, 1.18, worn));
	ALBEDO = mix(tint, vec3(.03, .035, .03), seam * .8);
	ROUGHNESS = mix(.42, .7, smoothstep(.85, 1.1, worn));
	NORMAL_MAP = texture(bumps, p * 3.1).rgb;
	NORMAL_MAP_DEPTH = .35;
	AO = 1. - seam * .5;
}
