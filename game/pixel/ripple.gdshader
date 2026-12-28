shader_type spatial;
// 물확의 물낯(kind 0)과, 물에 되비친 볕이 벽과 지붕에 일렁이는 무늬(kind 1). 점마다 셈해 도트로 떨어진다.
render_mode cull_disabled, unshaded, shadows_disabled, blend_add, depth_draw_never;
#include "res://pixel/fold.gdshaderinc"
uniform vec2 size = vec2(1.);
uniform int kind = 1;
uniform float now = 0.;
uniform vec3 tint : source_color = vec3(1., .78, .46);
uniform float power = .3;

float web(vec2 p, float t) {
	float m = 9., n = 9.;
	vec2 c = floor(p);
	for (int j = -1; j < 2; j++) for (int i = -1; i < 2; i++) {
		vec2 g = c + vec2(float(i), float(j));
		vec2 o = vec2(hash(g + 1.3), hash(g + 7.7));
		float d = distance(p, g + .5 + .42 * sin(t * (.6 + o.x) + o * 6.28));
		if (d < m) { n = m; m = d; } else n = min(n, d);
	}
	return n - m;
}

void fragment() {
	vec2 p = floor(UV * size * 96.) / 96.;
	float t = floor(now * 15.) / 15.;
	p += .05 * vec2(sin(p.y * 6. + t), cos(p.x * 5. + t * .8));
	float a = 1. - smoothstep(.0, .20, web(p * (kind == 0 ? 7. : 3.4), t));
	float b = 1. - smoothstep(.0, .26, web(p * (kind == 0 ? 5. : 2.3) + 4., t * .7));
	float k = floor((a * .6 + b * .5 + a * b) * 5.) / 5.;
	vec2 e = abs(UV * 2. - 1.);
	float edge = kind == 0 ? step(length(UV * 2. - 1.), .97) : (1. - smoothstep(.35, 1., length(e)));
	ALBEDO = tint * k * power * edge;
	ALPHA = 1.;
}
