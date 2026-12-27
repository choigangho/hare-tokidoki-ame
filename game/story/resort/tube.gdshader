shader_type spatial;
// 놀이터 플라스틱 통. UV = 통을 따라간 길이(m), 창 가운데에서 잰 둘레 길이(m). UV2.x = 창 반지름(없으면 0), UV2.y = 콘크리트로 바뀐 정도.
render_mode cull_disabled;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float glow = .1;
uniform float seg = 1.2;
varying float turned;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

// 무늬가 이음매(반 바퀴마다)에서 끊기지 않게 끝자락에서 건너편 무늬로 번져 간다. COLOR.a = 통 반지름.
float mark(vec2 uv, float span, vec2 size, float off) {
	return mix(texture(grain, uv * size + off).r, texture(grain, (uv - vec2(0., span * 2.)) * size + off).r, smoothstep(span * .45, span, uv.y));
}

void vertex() { turned = UV2.y; }

void fragment() {
	vec2 at = vec2(fract(UV.x / seg) * seg - seg * .5, UV.y);
	if (length(at) < UV2.x) discard;
	float span = COLOR.a * 1.5708;
	float a = mark(UV, span, vec2(.9, .7), 0.);
	float b = mark(UV, span, vec2(3.7, 3.1), .37);
	float c = mark(UV, span, vec2(.21, .33), .11);
	float seam = 1. - smoothstep(.004, .016, seg * .5 - abs(at.x));
	// 무릎과 신발이 쓸고 간 바닥은 뿌옇게 긁혀 있다.
	float scuff = smoothstep(.95, 1.12, mark(UV, span, vec2(.8, 14.), 0.));
	vec3 plastic = COLOR.rgb * mix(.86, 1.05, a);
	plastic = mix(plastic, vec3(dot(plastic, vec3(.33))) + .1, scuff * .22);
	// 콘크리트는 얼룩이 먼저 번지고 나중에 전부 덮는다.
	float t = smoothstep(.0, .34, turned * 1.34 - (1.13 - (c * .6 + a * .4)) * 1.9 - .12);
	t = clamp(t, step(.999, turned), 1.);
	float wet = smoothstep(1.0, .9, mark(UV, span, vec2(.35, .12), .6));
	vec3 stone = vec3(.40, .385, .355) * mix(.62, 1.16, smoothstep(.86, 1.12, a * b)) * mix(1., .55, wet * .8);
	vec3 dull = mix(plastic, vec3(dot(plastic, vec3(.3, .5, .2))), smoothstep(.05, .7, turned) * .75) * mix(1., .6, smoothstep(.1, .8, turned));
	ALBEDO = mix(dull, stone, t) * (1. - seam * mix(.55, .7, t));
	ROUGHNESS = mix(mix(.3, .62, max(scuff, smoothstep(0., .6, turned))), mix(.95, .35, wet), t);
	// 통은 빛을 조금 통과시켜 안쪽까지 제 색으로 물든다.
	EMISSION = plastic * glow * (1. - smoothstep(0., .3, turned)) * (1. - seam);
}
