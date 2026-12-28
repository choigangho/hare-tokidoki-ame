shader_type spatial;
// 도트 그림 한 장을 입은 면. 빛과 그림자를 점(1/32 m) 한가운데에서 셈해서, 한 점 안에서는 밝기가 갈리지 않는다.
render_mode cull_disabled, specular_disabled;
uniform sampler2D art : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D glow : filter_nearest_mipmap, repeat_enable, hint_default_black;
uniform vec2 dots = vec2(32.);
uniform float shine = 1.25;
uniform float blink = 0.;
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
	float g = texture(glow, UV).r;
	if (blink > 0.) g *= step(.12, fract(sin(floor(TIME * 11.) * 12.99) * 437.5)) * .75 + .25;
	ALBEDO = c.rgb;
	EMISSION = c.rgb * night + c.rgb * g * shine;
	// 스스로 빛나는 점은 둘레 등불을 덜 받는다. 안 그러면 그림이 하얗게 날아간다.
	ALBEDO *= 1. - g * .8;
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
