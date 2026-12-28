shader_type spatial;
// 젖은 길바닥. 아래에서 올려다본 화면(mirror)을 점마다 한 번씩만 읽어 비침도 도트로 찍힌다.
render_mode cull_disabled, specular_disabled;
uniform sampler2D art : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D wet : filter_nearest_mipmap, repeat_enable;
uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
uniform vec2 dots = vec2(32.);
// 그늘에서 남는 바탕빛(푸른 밤)
uniform vec3 night = vec3(.10, .115, .22);
varying vec3 at;
varying vec3 across;
varying vec3 downward;
varying vec2 cell;

float grid(vec2 p) {
	ivec2 q = ivec2(mod(p, 4.));
	const int m[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
	return (float(m[q.y * 4 + q.x]) + .5) / 16.;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	across = (MODEL_MATRIX * vec4(TANGENT, 0.)).xyz;
	downward = (MODEL_MATRIX * vec4(BINORMAL, 0.)).xyz;
}

void fragment() {
	vec4 c = texture(art, UV);
	if (c.a < .5) discard;
	cell = floor(UV * dots);
	vec2 off = (cell + .5 - UV * dots) / 32.;
	vec3 snapped = at + across * off.x + downward * off.y;
	LIGHT_VERTEX = (VIEW_MATRIX * vec4(snapped, 1.)).xyz;
	float w = texture(wet, UV).r;
	float puddle = step(.9, w);
	vec4 p0 = PROJECTION_MATRIX * vec4(VERTEX, 1.);
	vec4 p1 = PROJECTION_MATRIX * vec4(LIGHT_VERTEX, 1.);
	vec2 to = p1.xy / p1.w - p0.xy / p0.w;
	to.y *= sign((p0.y / p0.w) * (SCREEN_UV.y - .5) + 1e-9);
	vec2 look = SCREEN_UV + to * .5;
	look.y = 1. - look.y;
	float beat = floor(TIME * 7.);
	float n = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5);
	float near = clamp(6. / length(VERTEX), .15, 1.);
	// 웅덩이는 빗방울에 한 줄씩 흔들리고, 젖기만 한 돌은 위아래로 길게 번진다.
	vec3 clear = texture(mirror, look + vec2(sin(cell.y * 1.9 + cell.x * .35 + beat * 2.1) * .005 * near, sin(cell.x * .8 + beat * 1.7) * .004 * near)).rgb;
	vec3 smear = vec3(0.);
	float sum = 0.;
	for (int i = -3; i < 9; i++) {
		float k = 1. - abs(float(i) - 1.) / 9.;
		vec3 s = texture(mirror, look + vec2((n - .5) * .022, (float(i) + n - .5) * .026) * near).rgb;
		smear += s * s * k; sum += k;
	}
	smear = sqrt(smear / sum);
	float graze = pow(1. - clamp(dot(normalize(VIEW), NORMAL), 0., 1.), 1.6);
	vec3 seen = mix(smear * (.55 + .75 * n), clear, puddle);
	float amount = mix(clamp(w * 1.1, 0., 1.) * mix(.35, .95, graze), mix(.6, .95, graze), puddle);
	c.rgb *= mix(1., .5, w) * mix(1., .45, puddle);
	ALBEDO = c.rgb;
	EMISSION = c.rgb * night + seen * amount;
	float g = 0.;
	// 멀어질수록 푸른 밤안개가 몇 단으로 끼운다.
	float far = floor(clamp((length(VERTEX) - 16.) / 60., 0., 1.) * 8. + grid(FRAGCOORD.xy)) / 8.;
	EMISSION += vec3(.022, .026, .075) * far * (1. - g * .7);
	ROUGHNESS = 1.;
}

void light() {
	float face = clamp(dot(NORMAL, LIGHT) * .75 + .25, 0., 1.);
	float a = face * ATTENUATION;
	// 여섯 단으로 끊고 사이는 점을 엇갈려 찍는다.
	a = floor(sqrt(clamp(a, 0., 2.5)) * 6. + mix(.5, grid(cell), .7)) / 6.;
	DIFFUSE_LIGHT += a * a * LIGHT_COLOR / PI;
}
