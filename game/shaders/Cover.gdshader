shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;
// 마을을 위에서 내려다보며 가장 높은 면의 높이를 적는다. world/Cover.gd 가 한 번만 쓴다.
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;

void vertex() {
	POSITION = vec4(VERTEX.xy,1.,1.);
}

void fragment() {
	vec4 p = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,textureLod(depth_map,SCREEN_UV,0.).r,1.);
	float y = (INV_VIEW_MATRIX*vec4(p.xyz/p.w,1.)).y;
	// 바다 밑도 양수로 남긴다.
	ALBEDO = vec3(max(y+16.,0.));
}
