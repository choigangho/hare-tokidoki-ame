shader_type spatial;
// 볼풀 공. 깊이 묻힐수록 빛이 닿지 않아 어둡다.
uniform float level = .56;
varying float deep;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	deep = at.y;
}

void fragment() {
	float lit = smoothstep(level - .34, level + .03, deep);
	ALBEDO = COLOR.rgb * mix(.07, 1., lit);
	ROUGHNESS = .34;
	SPECULAR = mix(.05, .5, lit);
	EMISSION = COLOR.rgb * COLOR.rgb * .05 * lit;
}
