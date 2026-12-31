shader_type spatial;
// 돌담(tools/pixel/stone.py). 색은 점마다 정해져 있고, 빛은 점의 방향으로 받아 다섯 단으로 뚝뚝 끊는다. 틈은 하늘이 안 보이는 만큼 어둡다.
render_mode cull_disabled, specular_disabled;
#include "res://pixel/fold.gdshaderinc"
#include "res://pixel/dusk.gdshaderinc"
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D norm : filter_nearest_mipmap, repeat_disable;
uniform vec2 dots;
uniform float ppm = 96.;
uniform float open_sky = 3.5;
uniform float relief = 1.;
uniform vec3 tint : source_color = vec3(1.);
uniform float wet = 0.;
varying vec3 at;
varying vec3 across;
varying vec3 out_way;
varying vec2 cell;
varying float gap;
varying float depth;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	depth = CUSTOM0.x;
	out_way = (MODEL_MATRIX * vec4(NORMAL, 0.)).xyz;
}

void fragment() {
	vec2 q = UV * dots, wide = max(fwidth(q), vec2(1e-4)), seam = floor(q + .5);
	vec2 uv = (seam + clamp((q - seam) / wide, -.5, .5)) / dots, gx = dFdx(UV), gy = dFdy(UV);
	vec4 c = textureGrad(art, uv, gx, gy);
	if (c.a < .5) discard;
	cell = floor(q);
	vec4 n = textureGrad(norm, (cell + .5) / dots, gx, gy);
	vec3 b = n.xyz * 2. - 1.; gap = n.a;
	vec3 o = normalize(out_way), r = abs(o.y) > .9 ? vec3(1., 0., 0.) : normalize(cross(vec3(0., 1., 0.), o)), up = cross(o, r);
	vec3 w = normalize(mix(o, r * b.x + up * b.y + o * b.z, relief));
	NORMAL = normalize((VIEW_MATRIX * vec4(w, 0.)).xyz);
	// 빛과 그림자는 점 한가운데에서 셈한다
	vec2 off = (cell + .5 - q) / ppm;
	vec3 snapped = at + r * off.x - up * off.y;
	LIGHT_VERTEX = (VIEW_MATRIX * vec4(snapped + o * .012, 1.)).xyz;
	// 옆으로 가파른 면은 그림이 늘어나니, 깊이로도 점을 나눠 네모난 점을 지킨다
	float steep = smoothstep(1.1, 2.2, length(vec2(dFdx(depth), dFdy(depth))) / max(length(vec2(length(dFdx(UV * dots)), length(dFdy(UV * dots)))) / ppm, 1e-6));
	float k = floor(depth * ppm);
	c.rgb *= 1. + steep * (floor(hash(cell + k * vec2(3.7, 9.1)) * 3.) - 1.2) * .16;
	c.rgb *= tint;
	ALBEDO = c.rgb;
	float open_ = smoothstep(.25, .95, gap);
	EMISSION = c.rgb * shade(open_sky, w.y) * (.18 + .82 * open_);
	float far = clamp((length(VERTEX) - 16.) / 240., 0., 1.);
	EMISSION += HAZE * far;
	ROUGHNESS = 1.;
}

void light() {
	float a = clamp(dot(NORMAL, LIGHT) * 1.05, 0., 1.) * ATTENUATION * mix(.35, 1., smoothstep(.3, .85, gap));
	a = sqrt(clamp(a, 0., 2.5));
	a = floor(a * 5. + mix(.5, grid4(cell), .35)) / 5.;
	DIFFUSE_LIGHT += a * a * LIGHT_COLOR / PI;
}
