shader_type spatial;
// 돌담(tools/pixel/stone.py). 색은 점마다 정해져 있고, 빛은 점의 방향으로 받아 다섯 단으로 뚝뚝 끊는다. 틈은 하늘이 안 보이는 만큼 어둡다.
render_mode cull_disabled, specular_disabled;
#include "res://pixel/fold.gdshaderinc"
#include "res://pixel/dusk.gdshaderinc"
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D norm : filter_nearest_mipmap, repeat_disable;
uniform sampler2D norm_soft : filter_linear_mipmap, repeat_disable;
uniform vec2 dots;
uniform float ppm = 96.;
uniform float open_sky = 3.5;
uniform float calm = 2.;      // 틈의 그늘을 얼마나 풀어 주나
uniform float relief = 1.;
uniform vec3 tint : source_color = vec3(1.);
uniform float wet = 0.;
uniform float rake = 0.;      // 해를 등진 담: 노을 비친 하늘이 한쪽 위에서 스치는 만큼
uniform float speckle = 1.;      // 옆면에 새로 찍는 결의 세기
varying vec3 at;
varying vec3 across;
varying vec3 out_way;
varying vec2 cell;
varying float gap;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	out_way = (MODEL_MATRIX * vec4(NORMAL, 0.)).xyz;
}

void fragment() {
	vec2 q = UV * dots, wide = max(fwidth(q), vec2(1e-4)), seam = floor(q + .5);
	vec2 uv = (seam + clamp((q - seam) / wide, -.5, .5)) / dots, gx = dFdx(UV), gy = dFdy(UV);
	vec4 c = textureGrad(art, uv, gx, gy);
	if (c.a < .5) discard;
	cell = floor(q);
	vec4 n = textureGrad(norm, (cell + .5) / dots, gx, gy);
	vec2 off = (cell + .5 - q) / ppm;
	vec3 snapped = vec3(0.);
	// 가파른 옆면은 그림이 늘어나니, 겉면을 공간의 네모 칸으로 다시 나눠 칸 한가운데의 색을 읽는다(clay.gdshader 와 같은 셈)
	bool side = n.z * 2. - 1. < .84;
	if (side) {
		vec3 dx = dFdx(at), dy = dFdy(at), g = normalize(cross(dy, dx)), p3 = at * ppm, c3 = floor(p3 - .02 * g), move = (c3 + .5 - p3) / ppm;
		float e = dot(dx, dx), f = dot(dx, dy), h = dot(dy, dy), u = dot(move, dx), v = dot(move, dy), det = max(e * h - f * f, 1e-14);
		vec2 s = clamp(vec2(h * u - f * v, e * v - f * u) / det, -40., 40.) * (1. - smoothstep(.45, 1.1, max(length(dx), length(dy)) * ppm));
		vec2 to = UV + dFdx(UV) * s.x + dFdy(UV) * s.y;
		// 한 점 짜리 무늬가 비탈을 따라 줄로 늘어지지 않게 뭉쳐 읽고, 결은 칸마다 새로 찍는다
		float lod = max(1.6, log2(max(length(gx * dots), length(gy * dots))));
		vec4 c2 = textureLod(art, to, lod);
		if (c2.a > .9) c.rgb = c2.rgb;
		n = textureLod(norm_soft, to, max(lod - .6, 0.));
		cell = c3.xy + c3.z * vec2(3., 5.);
		float moss = smoothstep(.0, .06, c.g - max(c.r, c.b)), speck = floor(hash(cell) * 4.) / 3. - .5;
		c.rgb *= 1. + speck * mix(.17, .75, moss) * speckle;
		c.rgb += moss * max(speck, 0.) * vec3(.03, .025, 0.);
		float l = sqrt(max(max(c.r, c.g), max(c.b, 1e-4))), l2 = (floor(l * 11.) + .5) / 11.;      // 번지지 않게 밝기를 몇 단으로 끊는다
		c.rgb *= l2 * l2 / (l * l);
		snapped = at + dx * s.x + dy * s.y;
	}
	vec3 b = normalize(n.xyz * 2. - 1.); gap = n.a;
	vec3 o = normalize(out_way), r = abs(o.y) > .9 ? vec3(1., 0., 0.) : normalize(cross(vec3(0., 1., 0.), o)), up = cross(o, r);
	vec3 w = normalize(mix(o, r * b.x + up * b.y + o * b.z, relief));
	NORMAL = normalize((VIEW_MATRIX * vec4(w, 0.)).xyz);
	// 빛과 그림자는 점 한가운데에서 셈한다
	if (!side) snapped = at + r * off.x - up * off.y;
	LIGHT_VERTEX = (VIEW_MATRIX * vec4(snapped + o * .012, 1.)).xyz;
	c.rgb *= tint;
	ALBEDO = c.rgb;
	float open_ = smoothstep(.25, .95, gap);
	EMISSION = c.rgb * shade(open_sky, w.y) * mix(min(mix(.18, .72, min(calm, 1.)) + .28 * max(calm - 1., 0.), 1.), 1., open_);
	if (rake > 0.) {      // 밝은 면은 살구빛, 등진 면은 남보라로 몇 단에 갈라 준다
		float k = floor(clamp(dot(w, normalize(vec3(-.72, .55, .42))) * .9 + .12, 0., 1.) * 5. + .5) / 5.;
		EMISSION *= mix(vec3(1.), mix(vec3(.46, .47, .60), vec3(2.05, 1.72, 1.36), k), rake);
	}
	float far = clamp((length(VERTEX) - 16.) / 240., 0., 1.);
	EMISSION += HAZE * far;
	ROUGHNESS = 1.;
}

void light() {
	float a = clamp(dot(NORMAL, LIGHT) * 1.05, 0., 1.) * ATTENUATION * mix(min(mix(.35, .72, min(calm, 1.)) + .28 * max(calm - 1., 0.), 1.), 1., smoothstep(.3, .85, gap));
	a = sqrt(clamp(a, 0., 2.5));
	a = floor(a * 5. + mix(.5, grid4(cell), .35)) / 5.;
	DIFFUSE_LIGHT += a * a * LIGHT_COLOR / PI;
}
