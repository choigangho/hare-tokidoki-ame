shader_type spatial;
// 리조트 안쪽의 마감재. kind: 0 윤을 낸 석판, 1 물결무늬 카펫, 2 무늬목 판, 3 테라조, 4 천 벽지, 5 가구 천, 6 천장 흡음판
render_mode cull_disabled;
uniform int kind = 0;
uniform vec3 base : source_color = vec3(1.);
uniform vec3 other : source_color = vec3(.5);
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 at;
varying vec3 way;
varying vec3 dye;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
// 0 언저리에서 1 언저리까지 퍼지게 편 잔무늬
float cloud(vec2 p) { return clamp((texture(grain, p).r - .5) * 1.9 + .5, 0., 1.); }

void vertex() {
	dye = pow(COLOR.rgb, vec3(2.2));
	at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.)).xyz);
}

float joint(vec2 p, vec2 size, float wide) {
	vec2 f = (.5 - abs(fract(p / size) - .5)) * size;
	vec2 blur = fwidth(p) + .0005;
	// 멀어서 한 점보다 가늘어진 줄은 그만큼 옅어진다.
	vec2 thin = clamp(wide * 2.2 / blur, 0., 1.);
	return max((1. - smoothstep(wide, wide + blur.x, f.x)) * thin.x, (1. - smoothstep(wide, wide + blur.y, f.y)) * thin.y);
}

// 겹친 동심원 물결(青海波). 0~1 의 띠 무늬를 돌려준다.
float waves(vec2 p) {
	p.y *= 2.;
	float best = 0.;
	for (int row = 1; row >= -2; row--) {
		float y = floor(p.y) - float(row);
		float shift = mod(y, 2.) * .5;
		float x = floor(p.x - shift + .5) + shift;
		float r = length(vec2(p.x - x, (p.y - y) * .5)) * 2.;
		if (r < 1.) best = r;
	}
	return best;
}

void fragment() {
	vec3 n = abs(way);
	vec2 p = n.y > .55 ? at.xz : (n.x > n.z ? at.zy : at.xy);
	bool flat_side = n.y > .55;
	vec3 tint = base;
	float rough = .5;
	float gap = 0.;
	if (kind == 0) {
		vec2 size = vec2(.6);
		vec2 cell = floor(p / size);
		float h = hash(cell);
		vec2 q = p + vec2(h * 7.3, fract(h * 13.1) * 5.7);
		float soft = cloud(q * .32);
		float vein = (1. - smoothstep(.0, .06, abs(cloud(q * vec2(.23, .5) + cloud(q * .9) * .05) - .5))) * smoothstep(.4, .75, cloud(q * .27 + .6));
		tint = mix(base * .86, base * 1.06, soft) * (.955 + .09 * h);
		tint = mix(tint, other, vein * .4);
		tint *= .97 + .06 * cloud(q * 5.);
		gap = joint(p, size, .0012);
		tint *= 1. - gap * .5;
		rough = mix(.1, .22, cloud(p * .21)) + gap * .4;
	} else if (kind == 1) {
		vec2 q = p / .32;
		float r = waves(q);
		float band = smoothstep(.0, .06, abs(fract(r * 3. + .02) - .5) - .32);
		float tuft = cloud(p * 9.) * .5 + cloud(p * 23. + .4) * .5;
		tint = mix(base, other, band * .3 * clamp(1.3 - fwidth(q.x) * 5., .25, 1.)) * mix(.72, 1.22, smoothstep(.2, .8, tuft));
		tint *= mix(.86, 1.05, cloud(p * .17));
		rough = 1.;
	} else if (kind == 2) {
		float sheet = floor(p.x / .6);
		vec2 q = vec2(p.x * 1. + hash(vec2(sheet, 3.)) * 9., p.y + hash(vec2(sheet, 8.)) * 5.);
		float broad = cloud(vec2(q.x * .8, q.y * .07));
		float line = cloud(vec2(q.x * 9., q.y * .22));
		float pore = smoothstep(.55, .9, cloud(vec2(q.x * 24., q.y * .9)));
		tint = mix(base * .78, base * 1.14, broad * .6 + line * .4) * (1. - pore * .22) * (.95 + .1 * hash(vec2(sheet, 1.)));
		float edge = (.5 - abs(fract(p.x / .6) - .5)) * .6;
		gap = flat_side ? 0. : 1. - smoothstep(.0018, .0018 + fwidth(p.x), edge);
		tint *= 1. - gap * .7;
		rough = .34 + pore * .2 + line * .08;
	} else if (kind == 3) {
		vec2 q = p * 48.;
		vec2 cell = floor(q);
		float near = 9.;
		float id = 0.;
		for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) {
			vec2 c = cell + vec2(float(x), float(y));
			vec2 spot = c + vec2(hash(c), hash(c + 7.7));
			float d = length((q - spot) * mix(vec2(1.), vec2(1.5, .8), hash(c + 3.)));
			if (d < near) { near = d; id = hash(c + 1.3); }
		}
		float chip = (1. - smoothstep(.3, .3 + fwidth(q.x) + .02, near)) * step(.25, id);
		vec3 stone = id < .5 ? other : (id < .75 ? base * 1.25 : base * .55);
		tint = mix(base * mix(.93, 1.04, cloud(p * .6)), stone, chip * .55);
		rough = mix(.38, .24, chip) + .14 * cloud(p * .3);
	} else if (kind == 4) {
		float warp = cloud(vec2(p.x * 26., p.y * .9));
		float weft = cloud(vec2(p.x * .9, p.y * 30.) + .3);
		tint = base * mix(.9, 1.06, (warp + weft) * .5) * mix(.95, 1.03, cloud(p * .15));
		rough = .92;
	} else if (kind == 5) {
		vec2 q = p * 1300.;
		float knit = .5 + .5 * sin(q.x) * sin(q.y);
		float fade = clamp(1. - fwidth(q.x) * .5, 0., 1.);
		tint = base * dye * mix(1., mix(.8, 1.12, knit), fade) * mix(.88, 1.06, cloud(p * .9));
		rough = .96;
	} else {
		float worm = smoothstep(.62, .9, cloud(p * 3.6) * cloud(p.yx * 5.3 + .2) * 1.7);
		gap = joint(p, vec2(.6, .3), .0015);
		tint = base * (1. - worm * .2) * (1. - gap * .35);
		rough = .95;
	}
	if (kind != 5) tint *= dye;
	ALBEDO = tint;
	ROUGHNESS = rough;
	SPECULAR = kind == 1 || kind == 5 ? .15 : .5;
	AO = 1. - gap * .4;
	if (kind == 5 || kind == 1) { RIM = .25; RIM_TINT = .7; }
}
