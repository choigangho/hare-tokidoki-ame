shader_type sky;
// 비가 갠 뒤의 노을. 하늘도 점으로 찍고, 구름은 밑면부터 물든다.
global uniform float px_gloom;
global uniform vec4 px_low;
uniform vec3 sun = vec3(-.93, .2, -.3);
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float soft(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3. - 2. * f);
	return mix(mix(hash(i), hash(i + vec2(1., 0.)), f.x), mix(hash(i + vec2(0., 1.)), hash(i + vec2(1.)), f.x), f.y);
}
float puff(vec2 p) { return soft(p) * .5 + soft(p * 2.1 + 7.) * .27 + soft(p * 4.7 + 3.) * .15 + soft(p * 10.3) * .08; }
void sky() {
	const float N = 300.;
	vec2 a = floor(vec2(atan(EYEDIR.x, -EYEDIR.z), asin(clamp(EYEDIR.y, -1., 1.))) * N) / N;
	float mess = hash(a * N) - .5;
	float up = clamp(a.y + mess * .014, -.1, 1.5);
	vec3 c = mix(vec3(1., .60, .24), vec3(.93, .33, .16), smoothstep(.0, .22, up));
	c = mix(c, vec3(.52, .17, .21), smoothstep(.16, .52, up));
	c = mix(c, vec3(.16, .085, .20), smoothstep(.42, 1.15, up));
	vec3 d = vec3(sin(a.x) * cos(a.y), sin(a.y), -cos(a.x) * cos(a.y));
	float near = max(dot(d, normalize(sun)), 0.);
	c += vec3(1., .48, .14) * (pow(near, 9.) * .32 + pow(near, 70.) * .6);
	// 구름: 길게 누운 띠. 해를 보는 밑면은 금빛, 등은 자줏빛
	float t = floor(TIME * 5.) / 5. * .006;
	vec2 q = vec2(abs(a.x) * 2.4 + t, a.y * 9.);
	float body = puff(q) + mess * .05, under = puff(q - vec2(0., .28));
	float on = smoothstep(.50, .56, body) * smoothstep(.02, .12, a.y) * (1. - smoothstep(.8, 1.2, a.y));
	float lit = clamp((body - under) * 5. + .45, 0., 1.);
	lit = floor(lit * 5. + mess * .8 + .5) / 5.;
	vec3 cloud = mix(vec3(.30, .11, .19), mix(vec3(1., .42, .20), vec3(1., .74, .38), pow(near, 3.)), clamp(lit, 0., 1.));
	c = mix(c, cloud, on * .85);
	c = mix(c, vec3(1., .93, .70) * 1.5, step(.9988, near));
	float l = dot(c, vec3(.3, .55, .15));
	c = mix(vec3(l), c, .72);
	// 비구름: 겹겹이 뭉친 층이 천천히 흐른다. 등은 어둡고, 엷은 틈과 뭉치의 밑자락에 저문 하늘빛이 걸린다
	const float M = 620.;
	vec2 b = floor(vec2(atan(EYEDIR.x, -EYEDIR.z), asin(clamp(EYEDIR.y, -1., 1.))) * M) / M;
	float speck = hash(b * M) - .5;
	float lift = 1. / (.22 + max(b.y, 0.));      // 머리 위는 크게, 지평선 쪽은 납작하게 깔린다
	vec2 w = vec2(abs(b.x) * (1.2 + .5 * lift) + t * 3., lift * 1.5);
	vec2 bend = vec2(puff(w * 1.3 + 3.), puff(w * 1.3 + 19.)) - .5;
	float thick_ = puff(w * 1.5 + bend * 1.5) * .72 + puff(w * 5.2 + bend * 2.4 + 5.) * .28;
	float below = puff((w + vec2(0., .10)) * 1.5 + bend * 1.5) * .72 + puff((w + vec2(0., .10)) * 5.2 + bend * 2.4 + 5.) * .28;
	float relief = clamp((thick_ - below) * 4.2 + .5, 0., 1.);
	float gap_ = smoothstep(.52, .30, thick_);
	relief = floor(relief * 9. + speck * .9 + .5) / 9.; gap_ = floor(gap_ * 7. + speck * .9 + .5) / 7.;
	vec3 wet = mix(vec3(.052, .066, .098), vec3(.205, .245, .315), relief * .85);
	wet = mix(wet, vec3(.36, .42, .50), gap_ * .62);
	wet = mix(wet, vec3(.30, .335, .39), smoothstep(.24, .0, b.y) * .55);
	wet += vec3(.10, .062, .030) * smoothstep(.34, .0, b.y);      // 거리의 등이 낮은 구름에 번진 빛
	// 비가 갤 때(px_gloom 1 → 0)는 구름이 엷은 데부터 열리고, 열린 가장자리가 먼저 물든다
	vec3 fair = c * mix(vec3(.80, .84, .92), vec3(.86, .82, .78), near) * .8;
	float parted = mix(.86, .16, px_gloom);
	float open_ = px_gloom > .995 ? 0. : px_gloom < .005 ? 1. : smoothstep(parted + .05, parted - .05, thick_ + speck * .04);
	wet = mix(wet, wet * .7 + vec3(.46, .20, .10) * (.35 + near), (1. - px_gloom) * .8);
	// 낮은 해(Quiet.gd): 해 쪽 지평선은 노랗게 타고, 머리 위와 등 뒤는 보랏빛으로 가라앉는다
	if (px_low.w > .5) {
		vec3 dusk = mix(vec3(.98, .56, .20), vec3(.60, .24, .20), smoothstep(.0, .30, up));
		dusk = mix(dusk, vec3(.26, .12, .21), smoothstep(.20, .70, up));
		dusk = mix(dusk, vec3(.085, .055, .125), smoothstep(.55, 1.3, up));
		dusk = mix(dusk * vec3(.62, .60, .84), dusk, smoothstep(-.6, .7, dot(d, px_low.xyz)));
		vec3 fluff = mix(vec3(.20, .095, .17), mix(vec3(.80, .32, .19), vec3(1., .66, .28), pow(near, 3.)), lit);
		dusk = mix(dusk, fluff, on * .62);
		dusk += vec3(.75, .42, .12) * (pow(near, 14.) * .35 + pow(near, 160.) * .8);
		fair = mix(dusk, vec3(1.7, 1.35, .75), step(.9993, near));
	}
	COLOR = mix(wet, fair, open_);
}
