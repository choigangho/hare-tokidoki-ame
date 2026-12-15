shader_type spatial;
uniform sampler2D stones : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 ground;
varying float across;
void vertex() {
	// 침목 아래 직육면체의 아랫면을 넓혀 자갈 어깨를 만든다.
	across = VERTEX.z;
	if (VERTEX.y<0.) VERTEX.z *= 1.34;
	ground = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment() {
	float rock = texture(stones,ground*.88).r;
	float coarse = texture(stones,ground*.24).r;
	float value = .039+.29*rock+.073*coarse;
	vec3 ballast = vec3(1.02,.964,.896)*value;
	float oxide = 1.-smoothstep(.013,.13,abs(abs(across)-.184));
	ALBEDO = mix(ballast,ballast*vec3(1.,.685,.523),oxide);
	ROUGHNESS = .97;
}
