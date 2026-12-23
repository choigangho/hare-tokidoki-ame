shader_type spatial;

uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;

void fragment() {
	vec3 grain = texture(stone, UV).rgb;
	float fleck = texture(stone, UV * 2.7).g;
	float blotch = texture(stone, UV * 0.24).g;
	// UV2는 이음선에서 떨어진 거리와 단 코를 기준으로 한 깊이(m).
	float d = UV2.x + 0.36 * (blotch - 0.35) + 0.06 * (fleck - 0.35);
	float lane = smoothstep(0.02, 0.18, d) * (1.0 - smoothstep(0.68, 0.93, d));
	float tread_top = smoothstep(-0.014, 0.042, UV2.y);
	float mortar = smoothstep(0.38, 0.43, 0.7 * blotch + 0.3 * fleck);
	vec3 rock = mix(grain, vec3(0.56, 0.52, 0.45), mortar * 0.52);
	vec3 worn = mix(rock, vec3(0.64, 0.59, 0.51), 0.37 * tread_top * lane);
	ALBEDO = min(vec3(0.96), worn * COLOR.rgb * (1.0 + lane * (0.43 + tread_top * 0.15)));
	ROUGHNESS = 0.96 - 0.14 * lane * tread_top;
}
