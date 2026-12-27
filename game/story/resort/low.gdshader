shader_type spatial;
// 리조트의 불투명한 것은 모두 이 셰이더 하나로 칠한다. 종류가 하나라 켤 때 준비할 것이 적다.
// 무늬는 texel 크기의 네모 점으로 찍는다. kind: 0 밋밋함, 1 석판, 2 카펫, 3 나무 판, 4 테라조, 5 벽지, 6 천장판, 7 두 색 매트, 8 볼풀 공, 9 풀밭·모래
render_mode cull_disabled, specular_disabled;
uniform int kind = 0;
uniform vec3 base : source_color = vec3(1.);
uniform vec3 other : source_color = vec3(.5);
// 재질마다 점의 진하기
uniform float grit = .1;
uniform float glow = 0.;
// 볼풀 공이 이 높이 아래로 묻히면 어두워진다.
uniform float sunk = 0.;
varying vec3 at;
varying vec3 way;
varying vec3 dye;

float hash(vec2 p) {
	p = fract(p * vec2(.1031, .1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 91.7);
}

void vertex() {
	// 색이 짙은 것이 어두운 데서 까맣게 뭉개지지 않게 물을 조금 뺀다.
	dye = pow(mix(COLOR.rgb, vec3(dot(COLOR.rgb, vec3(.3, .5, .2))), .1), vec3(1.7));
	at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.)).xyz);
}

void fragment() {
	vec3 n = abs(way);
	vec2 p = n.y > .55 ? at.xz : (n.x > n.z ? at.zy : at.xy);
	float texel = kind == 9 ? .12 : .03;
	vec2 q = floor(p / texel + .001);
	// 멀어서 점이 화면 점보다 작아지면 옅어진다.
	float near = clamp(1.6 - fwidth(p.x + p.y) / texel, 0., 1.);
	float h = hash(q);
	vec3 tint = base;
	if (kind == 1) {
		vec2 cell = floor(p / .6);
		float edge = max(step(p.x - cell.x * .6, .02), step(p.y - cell.y * .6, .02));
		tint *= .9 + .16 * hash(cell);
		tint = mix(tint, other, step(.93, hash(floor(q / vec2(3., 1.)))) * .35);
		tint *= 1. - edge * .3 * near;
	} else if (kind == 2) {
		vec2 c = mod(q, 16.) - 8.;
		float r = abs(c.x) + abs(c.y);
		tint = mix(base, other, (step(6., r) * step(r, 7.) + step(r, 1.)) * .55 * near);
	} else if (kind == 3) {
		float sheet = floor(p.x / .3);
		tint *= (.86 + .22 * hash(vec2(sheet, 3.))) * (.92 + .16 * hash(vec2(q.x, floor(q.y / 9.))));
		if (n.y < .55) tint *= 1. - .45 * step(p.x - sheet * .3, .02) * near;
	} else if (kind == 4) {
		tint = mix(base, h > .92 ? other : base * 1.25, step(.8, h) * .7 * near);
	} else if (kind == 5) {
		tint *= .95 + .08 * step(.5, fract(p.x / .24));
	} else if (kind == 6) {
		vec2 f = fract(p / vec2(.6, .3)) * vec2(.6, .3);
		tint *= 1. - .22 * max(step(f.x, .02), step(f.y, .02)) * near;
	} else if (kind == 7) {
		vec2 tooth = .03 * vec2(sign(sin(p.y * 31.4)), sign(sin(p.x * 31.4)));
		vec2 cell = floor(p + tooth);
		vec2 f = fract(p + tooth);
		tint = mix(base, other, mod(cell.x + cell.y, 2.)) * (.88 + .16 * hash(cell));
		tint *= 1. - .6 * max(step(f.x, .02), step(f.y, .02)) * near;
	} else if (kind == 8) {
		tint *= mix(.1, 1., smoothstep(sunk - .34, sunk + .03, at.y));
	}
	tint *= dye * (1. + (h - .5) * grit * 2. * near);
	ALBEDO = tint;
	ROUGHNESS = 1.;
	EMISSION = tint * glow;
}
