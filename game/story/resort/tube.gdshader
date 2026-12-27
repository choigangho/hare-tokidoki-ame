shader_type spatial;
// 놀이터 플라스틱 통. UV = 통을 따라간 길이(m), 창 가운데에서 잰 둘레 길이(m). UV2.x = 창 반지름(없으면 0), UV2.y = 콘크리트로 바뀐 정도.
render_mode cull_disabled, specular_disabled;
uniform float glow = .1;
uniform float seg = 1.2;

float hash(vec2 p) {
	p = fract(p * vec2(.1031, .1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 91.7);
}

void fragment() {
	vec2 at = vec2(fract(UV.x / seg) * seg - seg * .5, UV.y);
	if (length(at) < UV2.x) discard;
	float seam = step(seg * .5 - abs(at.x), .015);
	float turned = UV2.y;
	float fine = hash(floor(UV / .03));
	float wide = hash(floor(UV / vec2(.24, .15)));
	vec3 plastic = COLOR.rgb * (.92 + .1 * fine);
	plastic = mix(plastic, vec3(dot(plastic, vec3(.33))), smoothstep(.05, .7, turned) * .75) * mix(1., .6, smoothstep(.1, .8, turned));
	// 콘크리트는 얼룩이 먼저 번지고 나중에 전부 덮는다.
	float t = step(1. - turned * 1.25, wide * .7 + fine * .3);
	vec3 stone = vec3(.40, .385, .355) * (.72 + .3 * fine) * mix(1., .7, step(.8, wide));
	ALBEDO = mix(plastic, stone, t) * (1. - seam * .5);
	ROUGHNESS = 1.;
	// 통은 빛을 조금 통과시켜 안쪽까지 제 색으로 물든다.
	EMISSION = plastic * glow * (1. - smoothstep(0., .3, turned)) * (1. - seam);
}
