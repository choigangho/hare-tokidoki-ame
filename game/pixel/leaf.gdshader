shader_type spatial;
// 꽃잎과 잎. 얇아서 뒤에서 든 볕이 제 빛깔로 비쳐 나온다. 그림의 glow 는 비치는 정도다. 바람에 아주 조금 흔들린다.
render_mode cull_disabled, specular_disabled;
#include "res://pixel/fold.gdshaderinc"
#include "res://pixel/dusk.gdshaderinc"
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D glow : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
uniform vec2 dots = vec2(32.);
uniform float ppm = 96.;
uniform float fine = 1.;
uniform float now = 0.;
varying vec2 cell;
varying float thin;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	float t = floor(now * 15.) / 15.;
	VERTEX += vec3(sin(t * 1.3 + p.x * 3. + p.z), 0., cos(t * 1.1 + p.z * 3.)) * .007 + vec3(sin(t * 3.7 + p.y * 9.), 0., 0.) * .002;
}

void fragment() {
	vec2 q = UV * dots;
	vec2 wide = max(fwidth(q), vec2(1e-4));
	vec2 seam = floor(q + .5);
	vec2 uv = mix(floor(q) + .5, seam + clamp((q - seam) / wide, -.5, .5), fine) / dots;
	vec4 c = textureGrad(art, uv, dFdx(UV), dFdy(UV));
	if (c.a < .5) discard;
	cell = floor(q);
	thin = textureGrad(glow, uv, dFdx(UV), dFdy(UV)).r;
	ALBEDO = c.rgb;
	EMISSION = c.rgb * SHADE * (fold.w < -1.5 ? fold.z : 1.);
	ROUGHNESS = 1.;
}

void light() {
	float n = dot(NORMAL, LIGHT);
	float a = max(clamp(n * .6 + .4, 0., 1.), clamp(-n * .7 + .3, 0., 1.) * 1.5 * thin) * ATTENUATION;
	a = sqrt(clamp(a, 0., 2.5));
	a = mix(floor(a * 6. + mix(.5, grid4(cell), .7)) / 6., a, fine);
	vec3 through = mix(vec3(1.), ALBEDO * 1.6 + .15, thin * step(n, 0.));
	DIFFUSE_LIGHT += a * a * LIGHT_COLOR * through / PI;
}
