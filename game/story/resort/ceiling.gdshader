shader_type spatial;
// 벌레 먹은 무늬의 석고 천장판(60×30cm). 군데군데 누렇게 물든 판이 있다.
render_mode cull_disabled;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 at;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }

void fragment() {
	vec2 p = at.xz;
	vec2 board = vec2(p.x / .606, p.y / .303);
	vec2 id = floor(board);
	vec2 edge = min(fract(board), 1. - fract(board)) * vec2(.606, .303);
	float seam = 1. - smoothstep(.001, .003 + fwidth(p.x), min(edge.x, edge.y));
	vec2 g = p * 46.;
	vec2 c = floor(g);
	float r = hash(c);
	vec2 spot = vec2(hash(c + 3.1), hash(c + 7.7)) * .6 + .2;
	float w = fwidth(g.x);
	float pit = (1. - smoothstep(.10, .24 + w, length((fract(g) - spot) * vec2(1., .6 + r)))) * step(.35, r) * clamp(1.3 - w, 0., 1.);
	float old = step(.955, hash(id + 5.)) * texture(grain, p * .7).r;
	vec3 tint = vec3(.80, .78, .71) * (.96 + .06 * hash(id));
	tint = mix(tint, vec3(.62, .52, .34), old * .5);
	ALBEDO = tint * (1. - pit * .5) * (1. - seam * .45);
	ROUGHNESS = .95;
}
