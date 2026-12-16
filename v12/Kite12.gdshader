shader_type spatial;
render_mode cull_disabled;
uniform vec2 flex;

mat2 turn(float a) {
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}

void vertex() {
	float side = sign(VERTEX.x);
	vec2 wrist = vec2(.405*side,.052);
	vec2 shoulder = vec2(.034*side,.014);
	mat2 outer = turn(side*flex.y*UV.y);
	mat2 inner = turn(side*flex.x*UV.x);
	VERTEX.xy = wrist + outer*(VERTEX.xy-wrist);
	VERTEX.xy = shoulder + inner*(VERTEX.xy-shoulder);
	NORMAL.xy = inner*outer*NORMAL.xy;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = .91;
	if (NORMAL.z<0.) {
		NORMAL = -NORMAL;
	}
}
