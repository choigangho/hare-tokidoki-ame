shader_type spatial;
// 벽과 바닥에 얇게 덧붙이는 자국과 띠(world/Marks.gd). 그림 한 장의 네 채널에 서로 다른 자국의 짙기가 들어 있다.
render_mode depth_draw_never, shadows_disabled;
uniform sampler2D sheet : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float finish_wet = 0.;
varying flat vec4 pick;
varying flat float rough;

void vertex() {
	pick = vec4(equal(ivec4(int(UV2.x+.5)),ivec4(0,1,2,3)));
	rough = UV2.y;
	// 멀리서 벽과 겹쳐 깜박이지 않도록 눈 쪽으로 아주 조금 당긴다.
	vec4 seen = MODELVIEW_MATRIX*vec4(VERTEX,1.);
	seen.xyz *= 1.-.0025;
	POSITION = PROJECTION_MATRIX*seen;
}

void fragment() {
	float far = length(VERTEX);
	if (far>48.) discard;
	float ink = dot(texture(sheet,UV),pick);
	// 빗날에는 바탕도 어두워지므로 본디 짙은 자국은 덜 어둡게 한다. 묽은 곳은 바탕이 비치고 짙은 곳은 알갱이가 보인다.
	ALBEDO = COLOR.rgb*mix(.72,1.18,ink)*mix(1.,mix(.95,.62,smoothstep(.03,.16,max(COLOR.r,max(COLOR.g,COLOR.b)))),finish_wet);
	// 여러 번 스민 것처럼 짙어져도 끝이 뭉툭하게 잘리지 않는다.
	ALPHA = (1.-exp(-6.*ink*COLOR.a))*(1.-smoothstep(34.,48.,far));
	ROUGHNESS = mix(rough,.45,finish_wet*.6);
	SPECULAR = .3;
}
