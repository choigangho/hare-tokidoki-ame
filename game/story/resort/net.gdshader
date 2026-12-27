shader_type spatial;
// 놀이틀 그물. 줄 굵기를 화면 크기에 맞춰 멀리서도 깜빡이지 않게 옅어진다.
render_mode cull_disabled, shadows_disabled;
uniform vec3 cord : source_color = vec3(.035);
uniform float pitch = .048;
uniform float thick = .0036;

float line(float v, float w) {
	float d = abs(fract(v / pitch + .5) - .5) * pitch;
	return clamp((thick * .5 - d) / w + .5, 0., 1.) * min(1., thick / w + .15);
}

void fragment() {
	float wu = max(fwidth(UV.x), .0004);
	float wv = max(fwidth(UV.y), .0004);
	ALBEDO = cord;
	ROUGHNESS = .9;
	ALPHA = clamp(max(line(UV.x, wu), line(UV.y, wv)), 0., 1.);
}
