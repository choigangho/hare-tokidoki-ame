shader_type spatial;
render_mode cull_disabled;
varying vec3 dye;

void vertex() {
	// 같은 돌풍이 진열대 왼쪽부터 지나간다. 한 주기의 총 회전 수를 정수로 맞춘다.
	float t = TIME * (TAU / 8.0) - INSTANCE_CUSTOM.a;
	float a = t * 2.0 - 1.84 * sin(t) + INSTANCE_CUSTOM.a * 5.0;
	mat2 spin = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
	VERTEX.xy = spin * VERTEX.xy;
	NORMAL.xy = spin * NORMAL.xy;
	dye = INSTANCE_CUSTOM.rgb;
}

void fragment() {
	vec3 paper = vec3(.97,.82,.57);
	float border = 1.0 - smoothstep(.024,.042,UV.y);
	ALBEDO = mix(dye,paper,max(border,UV.x*.76));
	ROUGHNESS = .78;
	BACKLIGHT = ALBEDO*.42;
}
