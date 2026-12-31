shader_type spatial;
// 코끝에 맺혀 부풀다가 떨어지는 물 한 방울(Reel.gd 의 drop). 뒤의 풍경이 거꾸로 비치고 가장자리가 밝다
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D seen : hint_screen_texture, filter_linear, repeat_disable;
uniform float neck = 1.;      // 매달린 동안은 위가 뾰족하다
varying vec3 own;
void vertex() { own = VERTEX; float up = clamp(VERTEX.y * 2., -1., 1.); float slim = mix(1., 1. - .85 * smoothstep(-.1, 1., up), neck); VERTEX.xz *= slim; VERTEX.y *= mix(1., 1. + .45 * step(0., up), neck); }
void fragment() {
	vec3 n = normalize(NORMAL); float rim = 1. - max(dot(n, VIEW), 0.);
	vec3 c = texture(seen, clamp(SCREEN_UV + vec2(n.x, -n.y) * vec2(-.16, -.24), 0., 1.)).rgb;
	vec3 tone = c * mix(1.25, .55, smoothstep(.35, .8, rim)) + vec3(.55, .68, .85) * smoothstep(.72, .98, rim) * 1.1 + vec3(.05, .065, .09);
	tone += vec3(1., .96, .88) * step(.93, dot(n, normalize(vec3(-.45, .6, .66)))) * 1.3 + vec3(1., .7, .4) * smoothstep(.80, .95, dot(n, normalize(vec3(.5, -.62, .6)))) * .35;
	ALBEDO = tone;
}
