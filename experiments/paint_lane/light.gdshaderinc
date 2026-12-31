// 물감처럼 나눈 빛: 밝은 면은 따뜻하게, 그늘은 푸른 보라로. 그림자 가장자리는 붓질 모양을 따름
uniform vec3 shade_sky : source_color = vec3(0.50, 0.64, 0.80);
uniform vec3 shade_low : source_color = vec3(0.56, 0.52, 0.64);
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
	float lit = mix(smoothstep(0.02, 0.14, l) * 0.74, 1.0, smoothstep(0.40, 0.66, l)) * a;
	float band = 4.0 * lit * (1.0 - lit);
	return sun / PI * lit * mix(vec3(1.0), vec3(1.12, 0.90, 0.78), band * 0.5);
}
