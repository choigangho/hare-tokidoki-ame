shader_type spatial;
// 검사 전용. 빛과 바람 없이 자리마다 다른 색을 칠해, 그려야 할 것이 빠졌는지만 견준다.
render_mode unshaded, cull_disabled, shadows_disabled;
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	ALBEDO = .15+.7*fract(place*vec3(.31,.43,.37));
}
