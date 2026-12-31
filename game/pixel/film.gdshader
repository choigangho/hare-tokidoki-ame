shader_type spatial;
// 영상 속의 영상: 이미 찍은 컷의 장을 화면·초점유리·인화지에 띄운다(Reel.gd 의 screens)
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D film : source_color, filter_nearest;
uniform float bright = 1.;
uniform float turned = 0.;      // 초점유리의 상은 뒤집혀 맺힌다
uniform float tube_ = 0.;      // 브라운관: 가로줄과 둥근 모서리
uniform float pale = 0.;      // 인화지: 떠오르기 전의 흰빛
uniform float mosaic = 0.;      // 굵은 도트의 가로 점 수. 0 이면 그대로
void fragment() {
	vec2 u = turned > .5 ? 1. - UV : UV;
	vec3 c = texture(film, u).rgb;
	if (mosaic > 0.) {      // 점마다 네 자리를 모아 한 색으로, 색은 몇 단으로 끊고 사이는 엇갈려 찍는다
		vec2 n = vec2(mosaic, floor(mosaic * .5625)), at = floor(u * n);
		c = vec3(0.);
		for (int i = 0; i < 16; i++) c += texture(film, (at + (vec2(float(i % 4), float(i / 4)) + .5) / 4.) / n).rgb / 16.;
		float d = fract(dot(mod(at, 2.), vec2(.5, .75)) + .125) - .5;
		c = pow(floor(pow(c * 1.15, vec3(.4545)) * 9. + d * .8 + .5) / 9., vec3(2.2));
	}
	vec2 e = abs(UV - .5) * 2.;
	float edge = smoothstep(1., .97, e.x) * smoothstep(1., .955, e.y);
	c *= mix(1., (.80 + .20 * step(.5, fract(UV.y * 54.))) * edge, tube_);
	ALBEDO = mix(c, vec3(.82, .78, .70), pale) * bright;
}
