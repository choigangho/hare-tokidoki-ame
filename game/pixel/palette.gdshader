shader_type canvas_item;
// 마지막 화면을 정해 둔 56색으로만 찍는다. 두 색 사이는 점을 엇갈려 찍어 잇는다.
uniform sampler2D colors : filter_nearest;
uniform vec2 dots = vec2(640., 360.);
uniform float dither = .032;
void fragment() {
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
}
