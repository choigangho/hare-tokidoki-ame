shader_type spatial;
// 영상 속의 영상: 이미 찍은 컷의 장을 화면·초점유리·인화지에 띄운다(Reel.gd 의 screens)
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D film : source_color, filter_nearest;
uniform float bright = 1.;
uniform float turned = 0.;      // 초점유리의 상은 뒤집혀 맺힌다
uniform float tube_ = 0.;      // 브라운관: 가로줄과 둥근 모서리
uniform float pale = 0.;      // 인화지: 떠오르기 전의 흰빛
void fragment() {
	vec2 u = turned > .5 ? 1. - UV : UV;
	vec3 c = texture(film, u).rgb;
	vec2 e = abs(UV - .5) * 2.;
	float edge = smoothstep(1., .97, e.x) * smoothstep(1., .955, e.y);
	c *= mix(1., (.80 + .20 * step(.5, fract(UV.y * 54.))) * edge, tube_);
	ALBEDO = mix(c, vec3(.82, .78, .70), pale) * bright;
}
