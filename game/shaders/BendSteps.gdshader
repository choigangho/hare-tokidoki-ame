shader_type spatial;
uniform sampler2D cement : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world;
varying float up;
void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	up = (mat3(MODEL_MATRIX)*NORMAL).y;
}

void fragment() {
	vec2 uv = world.xz*.63+world.y*vec2(.31,.4);
	float dust = texture(cement,uv*.83).r;
	vec3 stone = texture(grit,uv*1.67).rgb;
	float edge = min(UV.x,UV2.x)-.065;
	float base = min(edge,UV2.y);
	vec3 slab = stone*vec3(.61,.59,.55)*(.69+1.48*dust);
	float dirt = 1.-smoothstep(.0,.14,base+.085*(dust-.23));
	slab *= mix(vec3(1.),vec3(.62,.56,.49),dirt);
	slab *= .62+.38*smoothstep(-.006,.036,base);
	float pixel = max(.0001,fwidth(UV.y));
	if (up>.96) {
		// 단마다 앞 모서리 기준으로 홈을 내고 부채꼴 안쪽에서도 폭을 유지한다.
		float band = abs(UV.y-.045);
		float groove = min(band,abs(band-.014));
		float cut = 1.-smoothstep(.0026-pixel*.5,.0026+pixel*.5,groove);
		float far_cut = .37*(1.-smoothstep(.019,.022,band));
		slab *= 1.-.69*mix(cut,far_cut,smoothstep(.006,.015,pixel))*smoothstep(.015,.06,edge);
	} else if(up<.1) {
		slab *= .79+.17*smoothstep(.0,.045,-UV.y);
	} else {
		slab *= 1.12;
	}
	ALBEDO = slab;
	ROUGHNESS = .94;
}
