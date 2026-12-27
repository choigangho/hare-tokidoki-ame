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
	float fine = hash(floor(UV / .03));
	float wide = hash(floor(UV / vec2(.24, .15)));
	vec3 plastic = COLOR.rgb * (.92 + .1 * fine);
	// 콘크리트. 원심력으로 다져 만든 관이라 둘레를 따라 옅은 줄이 있고, 군데군데 물이 배어 있다.
	float ring = hash(vec2(floor(UV.x / .06), 2.));
	vec3 stone = COLOR.rgb * vec3(.40, .385, .355) * (.8 + .22 * fine + .12 * ring) * mix(1., .7, step(.86, wide));
	float seam = step(seg * .5 - abs(at.x), .015) * (1. - UV2.y);
	ALBEDO = mix(plastic, stone, UV2.y) * (1. - seam * .5);
	ROUGHNESS = 1.;
	// 통은 빛을 조금 통과시켜 안쪽까지 제 색으로 물든다.
	EMISSION = plastic * glow * (1. - UV2.y) * (1. - seam);
}
