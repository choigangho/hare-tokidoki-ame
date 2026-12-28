shader_type spatial;
// 시계 한 개. 그림 위에 바늘을 점으로 얹고, 유리창 안쪽은 그만큼 물러나 보이게 밀어 읽어 추를 흔든다.
render_mode cull_disabled;
#include "res://pixel/fold.gdshaderinc"
#include "res://pixel/dusk.gdshaderinc"
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D glow : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_black;
uniform vec2 dots = vec2(32.);
uniform float ppm = 96.;
uniform float fine = 1.;
uniform vec3 dial = vec3(0.);              // 글자판 가운데와 반지름(점)
uniform vec4 rod = vec4(0.);               // 추를 건 자리, 줄 길이, 추 반지름(점)
uniform vec2 swing = vec2(.12, 1.3);       // 흔들리는 각과 한 번 오가는 시간(초)
uniform vec4 pit = vec4(0.);               // 추가 보이는 유리창(점): 왼쪽, 위, 오른쪽, 아래
uniform vec3 ink : source_color = vec3(.21, .19, .195);   // 바늘 색
uniform float now = 0.;                    // 자정부터 센 초
instance uniform vec2 beat = vec2(0.);     // 시계마다 다른 추의 때와 몇 초 어긋난 시각
varying vec2 cell;
varying float gloss;

// 점 p 가 굵기 w 인 바늘에 드는 만큼
float hand(vec2 p, float turn, float from, float to, float w, float soft) {
	vec2 d = vec2(sin(turn), -cos(turn));
	float l = clamp(dot(p, d), from, to);
	return 1. - smoothstep(w - soft, w + soft, length(p - d * l));
}

void fragment() {
	vec2 q = UV * dots;
	vec2 wide = max(fwidth(q), vec2(1e-4));
	float soft = clamp(max(wide.x, wide.y) * .5, .02, 3.);
	bool in_pit = q.x > pit.x && q.x < pit.z && q.y > pit.y && q.y < pit.w;
	if (in_pit) {
		// 유리 뒤로 7cm 들어간 바닥
		float n = max(dot(NORMAL, VIEW), .2);
		q = clamp(q - vec2(dot(VIEW, TANGENT), dot(VIEW, BINORMAL)) / n * .05 * ppm, pit.xy + .5, pit.zw - .5);
	}
	vec2 seam = floor(q + .5);
	vec2 uv = mix(floor(q) + .5, seam + clamp((q - seam) / wide, -.5, .5), fine) / dots;
	vec4 c = textureGrad(art, uv, dFdx(UV), dFdy(UV));
	if (c.a < .5) discard;
	cell = floor(q);
	gloss = 0.;
	vec2 at_dot = mix(q, cell + .5, clamp(1.4 - max(wide.x, wide.y), 0., 1.));
	if (in_pit) {
		float turn = swing.x * sin((now / swing.y + beat.x) * TAU);
		vec2 p = at_dot - rod.xy, bob = vec2(sin(turn), cos(turn)) * rod.z;
		float stick = hand(p, PI - turn, 0., rod.z, .55, soft);
		c.rgb = mix(c.rgb, vec3(.55, .36, .14), stick);
		float r = length(p - bob);
		vec3 brass = mix(vec3(.93, .68, .28), vec3(.42, .24, .08), smoothstep(-.7, 1., dot(p - bob, vec2(.6, .8)) / rod.w));
		if (r < rod.w * .45 && r > rod.w * .28) brass *= .7;
		c.rgb = mix(c.rgb, brass, 1. - smoothstep(rod.w - soft, rod.w + soft, r));
		gloss = .35;
	} else if (dial.z > 0. && distance(at_dot, dial.xy) < dial.z) {
		vec2 p = at_dot - dial.xy;
		float s = now + beat.y, r = dial.z;
		float h = hand(p, s / 43200. * TAU, -r * .12, r * .48, max(.55, r * .062), soft);
		float m = hand(p, s / 3600. * TAU, -r * .14, r * .74, max(.4, r * .042), soft);
		c.rgb = mix(c.rgb, ink, max(h, m));
		if (r > 12.) c.rgb = mix(c.rgb, vec3(.42, .08, .05), hand(p, floor(s) / 60. * TAU, -r * .2, r * .78, .5, soft));
		c.rgb = mix(c.rgb, vec3(.5, .32, .1), 1. - smoothstep(r * .07, r * .07 + soft, length(p)));
		gloss = .5;
	}
	float g = textureGrad(glow, uv, dFdx(UV), dFdy(UV)).r;
	ALBEDO = c.rgb * (1. - g * .8);
	EMISSION = c.rgb * SHADE * (fold.w < -1.5 ? fold.z : 1.) + c.rgb * g;
	ROUGHNESS = 1.;
}

void light() {
	float face = clamp(dot(NORMAL, LIGHT) * .75 + .25, 0., 1.);
	float a = face * ATTENUATION;
	// 여섯 단으로 끊고 사이는 점을 엇갈려 찍는다.
	a = sqrt(clamp(a, 0., 2.5));
	a = mix(floor(a * 6. + mix(.5, grid4(cell), .7)) / 6., a, fine);
	DIFFUSE_LIGHT += a * a * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += gloss * pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.), 60.) * ATTENUATION * LIGHT_COLOR * .35 / PI;
}
