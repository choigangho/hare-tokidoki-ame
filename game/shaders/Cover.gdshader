shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
// 마을을 위에서 내려다볼 때 가장 높은 면의 높이를 적는다. world/Cover.gd 가 한 번만 쓴다.
varying float height;

void vertex() {
	height = (MODEL_MATRIX*vec4(VERTEX,1.)).y;
}

void fragment() {
	// 바다 밑도 양수로 남긴다.
	ALBEDO = vec3(max(height+16.,0.));
}
