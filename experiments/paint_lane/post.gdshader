shader_type canvas_item;
// 마지막 붓 거르개(쿠와하라): 잔결을 뭉개고 덩어리 가장자리는 살림
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float radius = 3.0;
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE; vec3 best = vec3(0.0); float sum = 0.0;
	int R = int(radius);
	for (int q = 0; q < 8; q++) {
		float a0 = float(q) * PI / 4.0; vec2 d = vec2(cos(a0), sin(a0)), t = vec2(-d.y, d.x);
		vec3 m = vec3(0.0), s = vec3(0.0); float w = 0.0;
		for (int i = 0; i <= R; i++) for (int j = -i; j <= i; j++) {
			vec3 c = textureLod(screen, SCREEN_UV + (d * float(i) + t * float(j) * 0.55) * px, 0.0).rgb;
			m += c; s += c * c; w += 1.0;
		}
		m /= w; s = abs(s / w - m * m); float k = 1.0 / (0.00002 + pow(s.r + s.g + s.b, 2.0) * 60.0);
		best += m * k; sum += k;
	}
	vec3 c = best / sum;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(g), c, 1.06);
	COLOR = vec4(c, 1.0);
}
