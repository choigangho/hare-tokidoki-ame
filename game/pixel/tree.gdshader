shader_type spatial;
// 마을 뼈대의 나무. 두 장을 엇갈려 세운 그림이고, 빛은 뭉치 전체가 둥근 것처럼 받는다.
render_mode cull_disabled, specular_disabled;
#include "res://pixel/dusk.gdshaderinc"
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 dots = vec2(32.);
uniform float ppm = 96.;
uniform float fine = 1.;
uniform float reach = 420.;
uniform float open_sky = 3.5;
varying vec2 cell;
varying vec3 round_;

float grid4(vec2 p) {
	ivec2 q = ivec2(mod(p, 4.));
	const int m[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
	return (float(m[q.y * 4 + q.x]) + .5) / 16.;
}

void vertex() { round_ = (MODEL_MATRIX * vec4(VERTEX.x * 1.6, VERTEX.y - .35, VERTEX.z * 1.6, 0.)).xyz; }

void fragment() {
	vec2 q = UV * dots;
	vec2 wide = max(fwidth(q), vec2(1e-4));
	vec2 seam = floor(q + .5);
	vec2 uv = mix(floor(q) + .5, seam + clamp((q - seam) / wide, -.5, .5), fine) / dots;
	vec4 c = textureGrad(art, uv, dFdx(UV), dFdy(UV));
	if (c.a < .4) discard;
	cell = floor(q);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(round_), 0.)).xyz);
	ALBEDO = c.rgb;
	float far = clamp((length(VERTEX) - 16.) / reach, 0., 1.);
	far = mix(floor(far * 8. + grid4(FRAGCOORD.xy)) / 8., far, fine);
	EMISSION = c.rgb * shade(open_sky, (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).y) * 1.2 + haze(VERTEX, INV_VIEW_MATRIX, far);
	ROUGHNESS = 1.;
}

void light() {
	float a = clamp(dot(NORMAL, LIGHT) * .65 + .35, 0., 1.) * ATTENUATION;
	a = sqrt(clamp(a, 0., 2.5));
	a = mix(floor(a * 6. + mix(.5, grid4(cell), .7)) / 6., a, fine);
	DIFFUSE_LIGHT += a * a * LIGHT_COLOR / PI;
}
