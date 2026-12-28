shader_type spatial;
// 전신 거울. 거울 뒤 눈에서 본 방(room)을 그대로 붙인다. 좌우는 거울이라 뒤집힌다.
render_mode cull_disabled, unshaded, shadows_disabled;
uniform sampler2D room : source_color, filter_linear;
void fragment() {
	// 오래된 유리라 조금 어둡고 누르스름하며 아주 살짝 운다.
	vec2 q = vec2(1. - UV.x, UV.y) + vec2(sin(UV.y * 9.) * .0012, sin(UV.x * 7.) * .0010);
	ALBEDO = texture(room, q).rgb * vec3(.90, .89, .83) + vec3(.010, .012, .012);
}
