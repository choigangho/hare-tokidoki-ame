shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/Breeze.gdshaderinc"
varying vec3 dye;

void vertex() {
	// 바람이 분 만큼 돈다. 하나씩 조금 어긋나게 둔다.
	float a = wx_run.w + .5*sin(wx_run.w*.5+INSTANCE_CUSTOM.a*3.) + INSTANCE_CUSTOM.a * 5.0;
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
