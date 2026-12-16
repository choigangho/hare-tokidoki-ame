shader_type spatial;
// 빗줄기 한 가닥(감독 MultiMesh). 위아래로 흐려지는 가는 반투명 막대, 빛 안 받음.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 color : source_color = vec4(0.75, 0.8, 0.85, 0.32);

varying float v_y;

void vertex() {
	v_y = VERTEX.y / 0.5 + 0.5;          // 0 아래 ~ 1 위
}

void fragment() {
	float a = color.a * smoothstep(0.0, 0.35, v_y) * smoothstep(1.0, 0.6, v_y);
	ALBEDO = color.rgb;
	ALPHA = a;
}
