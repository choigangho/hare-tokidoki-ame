shader_type spatial;
render_mode cull_disabled;
// 1인칭으로 보이는 몸. 눈에 바짝 붙은 살은 깨끗이 잘라 낸다. 점점이 비치게 지우면 팔다리에 구멍이 난 것처럼 보인다.
// 잘린 자리로 보이는 옷 속은 눈을 마주 보는 면처럼 칠해, 속이 빈 구멍이 아니라 이어진 천으로 보이게 한다.
uniform float veil = .2;

void fragment() {
	if (!IN_SHADOW_PASS && length(VERTEX)<veil) discard;
	ALBEDO = COLOR.rgb;
	ROUGHNESS = .85;
	if (!FRONT_FACING) NORMAL = normalize(-VERTEX);
}
