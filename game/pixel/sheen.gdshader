shader_type spatial;
// 진열창 유리. 맞은편 가게 줄과 서쪽 노을이 실제 자리대로 비친다. 비스듬히 볼수록, 멀수록 비침이 짙어 안이 안 보이고
// 앞에 다가서면 비침이 걷혀 안이 보인다. 안에서 볼 때는 거의 투명하다.
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
#include "res://pixel/fold.gdshaderinc"
uniform sampler2D across : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 out_way = vec3(0., 0., -1.);     // 유리의 바깥쪽(세계)
uniform float veil = 1.;      // 비침을 옅게. 멀리서만 보는 창은 작게 두어야 불 켜진 방이 보인다
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	vec3 p = (floor(at * 96.) + .5) / 96.;
	vec3 look = normalize(p - CAMERA_POSITION_WORLD);
	float face = -dot(look, out_way);
	vec3 r = reflect(look, out_way);
	// 유리가 살짝 울어 비친 모습이 물결친다.
	r.xy += (vec2(soft(p.xy * 2.3), soft(p.yx * 1.7 + 9.)) - .5) * .05;
	float t = (-3.4 - p.z) / min(r.z, -.02);
	vec3 h = p + r * t;
	vec3 c = texture(across, vec2((h.x + 28.6) / 24.56, 1. - h.y / 7.)).rgb * .95;
	vec3 dusk_ = mix(vec3(1., .62, .30), vec3(.46, .30, .42), clamp(h.y / 26., 0., 1.));
	float west = smoothstep(-28.2, -29.4, h.x);
	c = mix(c, vec3(.10, .075, .07), smoothstep(6.8, 7.1, h.y) * (1. - west));
	c = mix(c, dusk_, west * step(1.5, h.y));
	c = mix(c, vec3(.13, .10, .09), smoothstep(.1, -.05, h.y));
	float away = length(p - CAMERA_POSITION_WORLD);
	float a = mix(.20, .92, pow(1. - clamp(face, 0., 1.), 1.7)) * mix(.35, 1.25, smoothstep(.9, 5., away)) + smoothstep(9., 24., away) * .3;
	// 손자국과 닦은 자국
	a += (soft(p.xy * vec2(3., 9.) + p.z * 5.) - .5) * .05;
	if (face < 0.) a *= .22;
	ALBEDO = c;
	ALPHA = clamp(a * veil, min(.03, veil * .1), .95);
}
