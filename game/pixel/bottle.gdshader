shader_type spatial;
// 술병. 그림의 glow 는 유리가 비치는 정도다. 유리인 자리는 뒤에서 든 빛을 제 빛깔로 물들여 내보내고, 이름표와 마개는 여느 종이처럼 빛을 받는다.
render_mode cull_back, shadows_disabled;
#include "res://pixel/fold.gdshaderinc"
#include "res://pixel/dusk.gdshaderinc"
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D glow : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
uniform vec2 dots = vec2(32.);
uniform float ppm = 96.;
uniform float fine = 1.;
varying vec2 cell;
varying float glassy;

void fragment() {
	vec2 q = UV * dots;
	vec2 wide = max(fwidth(q), vec2(1e-4));
	vec2 seam = floor(q + .5);
	vec2 uv = mix(floor(q) + .5, seam + clamp((q - seam) / wide, -.5, .5), fine) / dots;
	vec2 gx = dFdx(UV), gy = dFdy(UV);
	cell = floor(q);
	glassy = textureGrad(glow, uv, gx, gy).r;
	ALBEDO = textureGrad(art, uv, gx, gy).rgb;
	// 가장자리는 유리가 두꺼워 어둡다.
	float mid = clamp(dot(NORMAL, VIEW), 0., 1.);
	ALBEDO *= mix(1., .45 + .65 * smoothstep(.1, .75, mid), glassy);
	EMISSION = ALBEDO * SHADE * (fold.w < -1.5 ? fold.z : 1.);
	ROUGHNESS = 1.;
}

void light() {
	float n = dot(NORMAL, LIGHT);
	float a = clamp(n * .75 + .25, 0., 1.);
	float b = clamp(.55 - .65 * n, 0., 1.);                          // 뒤에서 들어 몸통을 지나온 빛
	float s = sqrt(clamp(mix(a, b * 1.5, glassy) * ATTENUATION, 0., 2.5));
	s = mix(floor(s * 6. + mix(.5, grid4(cell), .7)) / 6., s, fine);
	DIFFUSE_LIGHT += s * s * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += ALBEDO * ALBEDO * glassy * b * ATTENUATION * LIGHT_COLOR * 1.5 / PI;
	SPECULAR_LIGHT += glassy * pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.), 70.) * step(0., n) * ATTENUATION * LIGHT_COLOR * .5 / PI;
}
