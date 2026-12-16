shader_type canvas_item;
// 시작 화면 3D 바깥의 김 너머 흐린 그림: 원본(TitleTown.view)을 1/8 로 줄이며 8×8 상자 평균(4×4 쌍선형 = 64 점 몫).
// ViewportTexture 에 밉맵이 없어 textureLod 대신 씀. TitleTown.gd 가 씀.
uniform sampler2D src : source_color, filter_linear, repeat_disable;
uniform vec2 src_px = vec2(0.00078125, 0.00138889);

void fragment() {
	vec3 c = vec3(0.0);
	for (int i = 0; i < 4; i++) for (int j = 0; j < 4; j++)
		c += texture(src, UV + (vec2(float(i), float(j)) * 2.0 - 3.0) * src_px).rgb;
	COLOR = vec4(c / 16.0, 1.0);
}
