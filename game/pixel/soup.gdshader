shader_type spatial;
// 국물의 겉면. 그릇이 기울어도 늘 눕고, 그릇 안벽에 닿는 데까지만 보인다. 기름방울이 떠다니고, 젓가락이 닿으면 둥글게 번지며, 위의 등이 비친다.
render_mode blend_mix, cull_disabled, specular_disabled, depth_draw_never, shadows_disabled;
#include "res://pixel/fold.gdshaderinc"
#include "res://pixel/dusk.gdshaderinc"
uniform mat4 bowl;               // 세계에서 그릇으로
uniform vec3 broth : source_color = vec3(.35, .16, .06);
uniform vec3 oil : source_color = vec3(.85, .55, .18);
uniform float body = .45;        // 겉면이 가리는 정도
uniform float slick = 1.;        // 기름의 양
uniform vec4 ring[6];            // 물결: 자리 x, z(세계), 지난 시간, 세기
uniform vec3 lamps[3];
uniform float drift = 0.;
uniform float gone = 0.;         // 다 마셔 갈 때
varying vec3 at;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }

float inner(float y) { return y < .0121 ? 0. : .104 * pow((y - .012) / .066, .42); }

vec3 drops(vec2 p, float cell, float seed, vec2 lean) {
	p = p / cell + lean;
	vec2 i = floor(p); vec3 best = vec3(0.);
	for (int a = -1; a <= 1; a++) for (int b = -1; b <= 1; b++) {
		vec2 k = i + vec2(float(a), float(b));
		float h = hash(k + seed), g = hash(k * 1.7 + seed + 4.);
		if (h < .34) continue;
		vec2 c = k + .5 + .30 * vec2(sin(drift * (.3 + g) + h * 30.), cos(drift * (.25 + h) + g * 30.));
		float r = mix(.10, .46, g * g), d = length(p - c);
		if (d < r) best = vec3(1., smoothstep(r * .62, r * .9, d), (p - c).x / r * -.6 + (p - c).y / r * -.6);
	}
	return best;
}

void fragment() {
	vec2 q = (floor(at.xz * 512.) + .5) / 512.;
	vec3 w = vec3(q.x, at.y, q.y);
	vec3 l = (bowl * vec4(w, 1.)).xyz;
	float r = length(l.xz), edge = inner(l.y);
	if (r > edge || l.y > .082) discard;
	vec2 lean = vec2(0.);
	for (int i = 0; i < 6; i++) {
		if (ring[i].w <= 0.) continue;
		vec2 d = q - ring[i].xy; float far = length(d), t = ring[i].z;
		float front = t * .16, wave = sin((far - front) * 420.) * exp(-pow((far - front) * 46., 2.)) * exp(-t * 2.6) * ring[i].w;
		lean += d / max(far, .002) * wave;
	}
	lean += .035 * vec2(soft(q * 46. + drift * .5) - .5, soft(q * 46. + 9. - drift * .4) - .5);
	vec3 n = normalize(vec3(-lean.x, 1., -lean.y));
	vec3 big = drops(q + lean * .004, .017, 3., vec2(drift * .01, 0.)), small = drops(q + lean * .004, .0075, 11., vec2(0., drift * .014));
	vec3 o = big.x > 0. ? big : small;
	float on = o.x * step(1. - slick, hash(floor(q * 40.)) + .2);
	vec3 c = mix(broth, mix(broth * 1.25, oil, .35 + .55 * o.y), on);
	c *= 1. + .55 * (lean.x + lean.y);
	float a = mix(1. - pow(1. - body, 1. / max(abs(dot(normalize(at - CAMERA_POSITION_WORLD), n)), .35)), .80, on * (.35 + .65 * o.y));
	float rim = smoothstep(.006, .0, edge - r);
	c = mix(c, oil * .9, rim * .6); a = max(a, rim * .7);
	ALBEDO = c;
	EMISSION = c * shade(1., 1.);
	vec3 v = normalize(at - CAMERA_POSITION_WORLD), m = reflect(v, n);
	float s = 0.;
	for (int i = 0; i < 3; i++) s += pow(max(dot(m, normalize(lamps[i] - at)), 0.), 260.);
	s = floor(min(s, 1.) * 4. + grid4(at.xz * 512.) * .8) / 4.;
	EMISSION += vec3(1., .84, .58) * s * .9 + vec3(.30, .20, .12) * pow(1. - abs(dot(v, n)), 4.) * .16;
	NORMAL = (VIEW_MATRIX * vec4(n, 0.)).xyz;
	ALPHA = clamp(max(a, s), 0., 1.) * (1. - gone * .5);
}

void light() {
	float face = clamp(dot(NORMAL, LIGHT) * .75 + .25, 0., 1.);
	DIFFUSE_LIGHT += face * ATTENUATION * LIGHT_COLOR / PI * .6;
}
