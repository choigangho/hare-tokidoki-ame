shader_type spatial;
// 그릇과 그 안의 것. dot.gdshader 와 같은 빛을 받고, 국물에 잠긴 만큼 국물 빛에 묻힌다. 집어 올린 면(rope)은 마디의 자리를 그림으로 받아 여기서 둥근 가닥으로 세운다.
render_mode cull_disabled, specular_disabled;
#include "res://pixel/fold.gdshaderinc"
#include "res://pixel/dusk.gdshaderinc"
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 dots = vec2(32.);
uniform float ppm = 512.;
uniform float fine = 1.;
uniform float level = -99.;      // 국물 겉면의 높이(세계)
uniform vec3 broth : source_color = vec3(.35, .16, .06);
uniform float thick = 60.;       // 1 m 에 묻히는 정도. 클수록 탁하다
uniform float sheen = 0.;        // 젖은 윤기
uniform sampler2D hung : filter_nearest, repeat_disable;
uniform vec2 knots = vec2(0.);   // 마디 수와 가닥 수. 0 이면 보통 물건
uniform float girth = .0019;
instance uniform vec4 bite = vec4(0., 0., 0., 0.);      // 베어 문 자리(물건 기준 가운데)와 반지름
varying vec3 at;
varying vec3 across;
varying vec3 downward;
varying vec3 here;

vec4 curve(float t) { return .5 * vec4(-t + 2. * t * t - t * t * t, 2. - 5. * t * t + 3. * t * t * t, t + 4. * t * t - 3. * t * t * t, -t * t + t * t * t); }
vec4 slope(float t) { return .5 * vec4(-1. + 4. * t - 3. * t * t, -10. * t + 9. * t * t, 1. + 8. * t - 9. * t * t, -2. * t + 3. * t * t); }

void vertex() {
	here = VERTEX;
	if (knots.x > 0.) {
		float g = UV2.y * (knots.x - 1.), k = min(floor(g), knots.x - 2.);
		vec4 a = curve(g - k), da = slope(g - k);
		vec3 mid = vec3(0.), way = vec3(0.);
		for (int i = 0; i < 4; i++) {
			vec3 s = texelFetch(hung, ivec2(int(clamp(k + float(i) - 1., 0., knots.x - 1.)), int(UV2.x)), 0).rgb;
			mid += s * a[i]; way += s * da[i];
		}
		way = length(way) < 1e-5 ? vec3(0., 1., 0.) : normalize(way);
		vec3 s = normalize(cross(way, abs(way.y) < .9 ? vec3(0., 1., 0.) : vec3(1., 0., 0.))), u = cross(s, way);
		vec3 o = s * cos(UV.x * TAU) + u * sin(UV.x * TAU);
		float r = girth * smoothstep(0., .03, UV2.y) * smoothstep(1., .97, UV2.y);
		VERTEX = mid + o * r; NORMAL = o; TANGENT = normalize(cross(way, o)); BINORMAL = way;
	}
	at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	across = (MODEL_MATRIX * vec4(TANGENT, 0.)).xyz;
	downward = (MODEL_MATRIX * vec4(BINORMAL, 0.)).xyz;
}

void fragment() {
	if (bite.w > 0.) {
		vec2 d = here.xz - bite.xz;
		if (length(d) + .0022 * sin(atan(d.y, d.x) * 13.) < bite.w) discard;
	}
	vec2 q = UV * dots;
	vec2 wide = max(fwidth(q), vec2(1e-4));
	vec2 seam = floor(q + .5);
	vec2 uv = mix(floor(q) + .5, seam + clamp((q - seam) / wide, -.5, .5), fine) / dots;
	vec4 c = textureGrad(art, uv, dFdx(UV), dFdy(UV));
	if (c.a < .5) discard;
	vec2 off = (floor(q) + .5 - q) / ppm;
	vec3 snapped = at + across * off.x + downward * off.y;
	LIGHT_VERTEX = (VIEW_MATRIX * vec4(snapped, 1.)).xyz;
	float deep = level - snapped.y;
	float in_ = deep > 0. ? 1. - exp(-deep * thick) : 0.;
	vec3 b = mix(c.rgb, broth * (.80 + .35 * c.rgb), in_);
	ALBEDO = b;
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).y;
	EMISSION = b * shade(1., up);
	if (sheen > 0. && deep < .001) {      // 기름과 국물이 묻은 자리의 잔빛
		vec3 n = normalize(NORMAL), v = normalize(-VERTEX);
		float s = pow(clamp(dot(normalize(v + normalize((VIEW_MATRIX * vec4(.25, 1., .1, 0.)).xyz)), n), 0., 1.), 34.);
		s *= smoothstep(.50, .80, soft(floor(q) * .21 + at.xz * 40.));      // 평평한 면이 통째로 번들거리지 않고 기름진 데만 얼룩덜룩 빛난다
		EMISSION += vec3(1., .86, .62) * sheen * floor(s * 3. + .4) / 3. * .34;
	}
	// 국물 금: 겉면에 닿은 둘레에 기름이 모인다
	if (abs(deep) < .0011) EMISSION += broth * .5;
	ROUGHNESS = 1.;
}

void light() {
	float face = clamp(dot(NORMAL, LIGHT) * .75 + .25, 0., 1.);
	float a = sqrt(clamp(face * ATTENUATION, 0., 2.5));
	DIFFUSE_LIGHT += a * a * LIGHT_COLOR / PI * .66;      // 등 바로 밑이라 하얗게 날지 않게
}
