// 물감처럼 나눈 빛: 밝은 면은 따뜻하게, 그늘은 푸른 보라로. 그림자 가장자리는 붓질 모양을 따름
uniform vec3 shade_sky : source_color = vec3(0.62, 0.68, 0.80);
uniform vec3 shade_low : source_color = vec3(0.56, 0.52, 0.62);
global uniform sampler2D stroke_tex : repeat_enable, filter_linear_mipmap_anisotropic;

vec4 stroke_at(vec3 p, vec3 n, float size) {
	vec3 a = abs(n);
	vec2 uv = a.y > a.x && a.y > a.z ? p.xz : (a.x > a.z ? p.zy : p.xy);
	return texture(stroke_tex, uv / size);
}
vec3 shade(vec3 n, float ao) {
	vec3 s = mix(shade_low, shade_sky, smoothstep(-0.7, 0.8, n.y));
	return s * mix(vec3(0.42, 0.40, 0.50), vec3(1.0), ao) * (0.88 + 0.22 * dot(n, vec3(-0.45, 0.2, 0.75)));
}

vec3 lit_tone(float l, float a, vec3 sun, float soft) {
	// 물감 세 단계. 어떤 경계는 또렷하고 어떤 경계는 풀림(soft)
	float e = mix(0.012, 0.16, soft);
	float face = smoothstep(0.10 - e, 0.10 + e, l) * 0.52 + smoothstep(0.42 - e, 0.42 + e, l) * 0.34 + smoothstep(0.78 - e, 0.78 + e, l) * 0.14;
	float core = smoothstep(0.50, 0.62, a), rim = smoothstep(0.12, 0.45, a) * (1.0 - core);
	return sun / PI * face * (vec3(core) + vec3(0.50, 0.30, 0.22) * rim);
}
