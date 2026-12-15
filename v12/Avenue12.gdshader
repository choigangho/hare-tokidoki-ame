shader_type spatial;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 paint : source_color;
uniform bool stripe;
varying vec2 place;
varying float top;

void vertex() {
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	// 얇은 연석의 옆면에도 깊이 방향으로 결이 이어지도록 투영한다.
	vec3 n = normalize(mat3(MODEL_MATRIX)*NORMAL);
	place = abs(n.y)>.7 ? p.xz : vec2(dot(p.xz,vec2(n.z,-n.x)),p.y);
	top = NORMAL.y;
}

void fragment() {
	float grit = texture(grain,place*.86).r;
	float scuff = texture(grain,place*.283).r;
	float wear = texture(grain,place*vec2(.137,.169)).r;
	float dust = smoothstep(.15,.25,wear+.58*(scuff-.19));
	float fleck = 1.-smoothstep(.104,.148,grit+.38*(scuff-.19)+.063*dust);
	float close = 1.-smoothstep(.014,.066,length(fwidth(place)));
	vec3 base = paint*(.64+.27*dust+.48*(grit-.19)+.51*(scuff-.19));
	if (stripe) {
		// 차선 아래로 거친 골재가 드러난 부분. 픽셀보다 작아지면 서서히 흐린다.
		base = mix(base,vec3(.074,.075,.079),fleck*close*.86);
	} else {
		base = mix(paint*.75,base,.48);
		base *= mix(vec3(.72,.68,.64),vec3(1.),max(top,0.));
	}
	ALBEDO = base;
	ROUGHNESS = .88;
}
