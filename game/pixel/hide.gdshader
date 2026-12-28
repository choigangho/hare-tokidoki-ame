shader_type spatial;
// 가죽. dot.gdshader 와 같은 도트 그림에, 걸음을 따라 미끄러지는 은은한 윤기를 얹는다. 윤기도 점(1/96 m)마다 한 값이다.
render_mode cull_disabled;
#include "res://pixel/fold.gdshaderinc"
#include "res://pixel/dusk.gdshaderinc"
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 dots = vec2(32.);
uniform float ppm = 96.;
uniform float fine = 1.;
uniform float wax = .55;       // 윤기의 세기
varying vec3 at;
varying vec3 across;
varying vec3 downward;
varying vec2 cell;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	across = (MODEL_MATRIX * vec4(TANGENT, 0.)).xyz;
	downward = (MODEL_MATRIX * vec4(BINORMAL, 0.)).xyz;
}

void fragment() {
	vec2 q = UV * dots;
	vec2 wide = max(fwidth(q), vec2(1e-4));
	vec2 seam = floor(q + .5);
	vec2 uv = mix(floor(q) + .5, seam + clamp((q - seam) / wide, -.5, .5), fine) / dots;
	vec2 gx = dFdx(UV), gy = dFdy(UV);
	vec4 c = textureGrad(art, uv, gx, gy);
	if (c.a < .5) discard;
	cell = floor(q);
	vec2 off = (cell + .5 - q) / ppm;
	LIGHT_VERTEX = (VIEW_MATRIX * vec4(at + across * off.x + downward * off.y, 1.)).xyz;
	// 바느질 땀과 눌린 줄이 윤기를 끊는다.
	const vec3 LUM = vec3(.3, .55, .15);
	float l = dot(c.rgb, LUM);
	float r = dot(textureGrad(art, uv + vec2(1. / dots.x, 0.), gx, gy).rgb, LUM), d = dot(textureGrad(art, uv + vec2(0., 1. / dots.y), gx, gy).rgb, LUM);
	NORMAL = normalize(NORMAL + (TANGENT * (l - r) + BINORMAL * (l - d)) * .9);
	ALBEDO = c.rgb;
	EMISSION = c.rgb * SHADE * (fold.w < -1.5 ? fold.z : 1.);
	ROUGHNESS = 1.;
}

void light() {
	float a = sqrt(clamp(clamp(dot(NORMAL, LIGHT) * .75 + .25, 0., 1.) * ATTENUATION, 0., 2.5));
	a = mix(floor(a * 6. + mix(.5, grid4(cell), .7)) / 6., a, fine);
	DIFFUSE_LIGHT += a * a * LIGHT_COLOR / PI;
	float s = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.), 22.) * step(0., dot(NORMAL, LIGHT));
	s *= .62 + .5 * hash(cell);
	SPECULAR_LIGHT += s * wax * ATTENUATION * LIGHT_COLOR * (ALBEDO * .75 + .10) / PI * 2.;
}
