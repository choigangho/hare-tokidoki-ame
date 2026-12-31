// 물감처럼 나눈 빛: 밝은 면은 따뜻하게, 그늘은 푸른 보라로. 그림자 가장자리는 붓질 모양을 따름
uniform vec3 shade_sky : source_color = vec3(0.42, 0.55, 0.70);
uniform vec3 shade_low : source_color = vec3(0.44, 0.40, 0.47);
global uniform sampler2D stroke_tex : repeat_enable, filter_linear_mipmap_anisotropic;

vec4 stroke_at(vec3 p, vec3 n, float size) {
	vec3 a = abs(n);
	vec2 uv = a.y > a.x && a.y > a.z ? p.xz : (a.x > a.z ? p.zy : p.xy);
	return texture(stroke_tex, uv / size);
}
vec3 shade(vec3 n, float ao) {
	vec3 s = mix(shade_low, shade_sky, smoothstep(-0.7, 0.8, n.y));
	return s * mix(0.42, 1.0, ao) * (0.84 + 0.30 * dot(n, vec3(-0.45, 0.2, 0.75)));
}

vec3 lit_tone(float l, float a, vec3 sun) {
	// 면마다 딱 끊기는 세 단계 빛. 그림자 경계에는 가는 붉은 띠
	float face = l < 0.03 ? 0.0 : mix(0.50, 1.0, smoothstep(0.22, 0.58, l));
	float core = smoothstep(0.52, 0.60, a), rim = smoothstep(0.12, 0.40, a) * (1.0 - core);
	return sun / PI * face * (vec3(core) + vec3(0.62, 0.20, 0.10) * rim);
}
