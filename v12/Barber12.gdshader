shader_type spatial;

// 원통 둘레에서 띠의 위상만 이동시켜 양쪽 금속 덮개는 고정한다.
void fragment() {
	float t = fract(UV.y * 3.0 + UV.x - TIME * .21);
	float w = clamp(fwidth(t),.002,.09);
	float red = smoothstep(.04-w,.04+w,t) - smoothstep(.31-w,.31+w,t);
	float blue = smoothstep(.53-w,.53+w,t) - smoothstep(.80-w,.80+w,t);
	vec3 hue = mix(vec3(.87,.83,.71),vec3(.64,.047,.031),red);
	ALBEDO = mix(hue,vec3(.023,.15,.36),blue);
	EMISSION = ALBEDO*.22;
	ROUGHNESS = .19;
}
