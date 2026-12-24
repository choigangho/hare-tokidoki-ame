shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
// 마을을 위에서 내려다볼 때 가장 높은 면의 높이를 적는다. world/Cover.gd 가 한 번만 쓴다.
// 빗소리에 쓸 지붕의 재질. 1 유리, 2 기와, 3 양철, 4 그 밖. 9면 집 지붕(Roof.gdshader)이라 UV.x에 적힌 종류를 읽는다.
uniform int skin = 4;
varying float height;
varying flat float kind;

void vertex() {
	height = (MODEL_MATRIX*vec4(VERTEX,1.)).y;
	int roof = int(UV.x+.5);
	kind = float(skin!=9 ? skin : roof==1 || roof==3 ? 2 : roof==2 ? 3 : 4);
}

void fragment() {
	// 바다 밑도 양수로 남긴다.
	ALBEDO = vec3(max(height+16.,0.),kind,0.);
}
