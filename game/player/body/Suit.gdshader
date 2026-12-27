shader_type spatial;
render_mode cull_disabled;
// 1인칭으로 보이는 몸. 눈에 바짝 붙은 살은 깨끗이 잘라 내고, 잘린 자리로 보이는 옷 속은 어둡게 메운다.
// 점점이 비치게 지우면 팔다리에 구멍이 난 것처럼 보인다.
uniform float veil = .2;
// 몸통에서 떼어 낸 가슴 위쪽을 자를지. COLOR.a 가 .5 보다 작으면 떼어 낸 쪽이다.
uniform bool open_top = true;

void fragment() {
	if (!IN_SHADOW_PASS && (length(VERTEX)<veil || open_top && COLOR.a<.5)) discard;
	ALBEDO = FRONT_FACING ? COLOR.rgb : COLOR.rgb*.12;
	ROUGHNESS = .85;
	SPECULAR = FRONT_FACING ? .5 : 0.;
}
