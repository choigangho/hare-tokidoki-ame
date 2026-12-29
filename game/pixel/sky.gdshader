shader_type sky;
// 비가 갠 뒤의 노을. 하늘도 점으로 찍고, 구름은 밑면부터 물든다.
global uniform float px_gloom;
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
	// 비구름: 낮게 깔려 천천히 흐르는 잿빛 푸른 층
	vec2 w = vec2(abs(a.x) * 1.7 + t * 2., a.y * 4.6);
	float roll = floor((puff(w) * .7 + puff(w * 2.3 + 11.) * .3 + mess * .05) * 12.) / 12.;
	vec3 wet = mix(vec3(.120, .150, .205), vec3(.245, .290, .365), smoothstep(.28, .72, roll)) * mix(1.25, .75, smoothstep(.0, .7, up));
	COLOR = px_gloom > .5 ? wet : c * mix(vec3(.80, .84, .92), vec3(.86, .82, .78), near) * .8;
}
