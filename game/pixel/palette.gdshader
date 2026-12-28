shader_type canvas_item;
// 마지막 화면을 정해 둔 56색으로만 찍는다. 두 색 사이는 점을 엇갈려 찍어 잇는다.
uniform sampler2D colors : filter_nearest;
uniform vec2 dots = vec2(640., 360.);
uniform float dither = .032;
// 1이면 색을 줄이지 않고 가장자리만 어둡게 눌러 필름처럼 마무리한다.
uniform float fine = 1.;
// 가게에 드나들 때 네모 조각으로 가리는 정도
uniform float wipe = 0.;
void cover(inout vec4 c, vec2 uv) {
	vec2 block = floor(uv * vec2(32., 18.));
	float order = fract(sin(dot(block, vec2(12.9898, 78.233))) * 43758.5) * .5 + length((block + .5) / vec2(32., 18.) - .5) * .7;
	c.rgb = mix(c.rgb, vec3(.03, .025, .055), step(order, wipe * 1.05) * step(.001, wipe));
}
void fragment() {
	if (fine > .5) {
		vec3 f = texture(TEXTURE, UV).rgb;
		vec2 e = (UV - .5) * vec2(1.05, 1.);
		f *= 1. - smoothstep(.12, .62, dot(e, e) * 1.5) * .5;
		// 어두운 곳은 푸르게, 밝은 곳은 따뜻하게
		float l = dot(f, vec3(.3, .55, .15));
		f = mix(f, f * f * (3. - 2. * f), .45);
		f += mix(vec3(-.004, .0, .014), vec3(.02, .006, -.012), smoothstep(.05, .7, l));
		f += (fract(sin(dot(floor(UV * dots) + fract(TIME) * 61., vec2(12.9898, 78.233))) * 43758.5) - .5) * .014;
		COLOR = vec4(f, 1.);
		cover(COLOR, UV);
	} else {
	vec2 q = floor(UV * dots);
	vec3 c = texture(TEXTURE, (q + .5) / dots).rgb;
	const int m[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
	ivec2 b = ivec2(mod(q, 4.));
	c += ((float(m[b.y * 4 + b.x]) + .5) / 16. - .5) * dither;
	float best = 1e9;
	vec3 to = c;
	int n = textureSize(colors, 0).x;
	for (int i = 0; i < n; i++) {
		vec3 p = texelFetch(colors, ivec2(i, 0), 0).rgb;
		vec3 d = p - c;
		float r = (p.r + c.r) * .5;
		// 사람 눈이 느끼는 차이에 가깝게 붉은색과 푸른색의 무게를 바꾼다.
		float e = (2. + r) * d.r * d.r + 4. * d.g * d.g + (3. - r) * d.b * d.b;
		if (e < best) { best = e; to = p; }
	}
	COLOR = vec4(to, 1.);
	cover(COLOR, UV);
	}
}
