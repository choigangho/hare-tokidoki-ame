shader_type spatial;
// 끓는 솥. 점으로 찍힌 물결과 터지는 거품
render_mode cull_disabled, unshaded, shadows_disabled;
#include "res://pixel/fold.gdshaderinc"
uniform vec2 size = vec2(.5, .5);
void vertex() { VERTEX = (inverse(MODEL_MATRIX) * vec4(folded((MODEL_MATRIX * vec4(VERTEX, 1.)).xyz), 1.)).xyz; }
void fragment() {
	vec2 n = floor(UV * size * 96.);
	if (length(UV - .5) > .5) discard;
	float t = floor(TIME * 12.) / 12.;
	float a = soft(n * .12 + vec2(t * 1.3, -t)) + soft(n * .21 - vec2(t, t * 1.7)) * .7;
	vec3 c = mix(vec3(.42, .24, .10), vec3(.86, .66, .36), step(.8, a) * .6 + step(1.1, a) * .4);
	vec2 b = floor(n / 6.); float life = fract(t * 1.6 + hash(b)); vec2 m = mod(n, 6.) - 2.5 - (vec2(hash(b + 3.), hash(b + 5.)) - .5) * 2.;
	float ring = abs(length(m) - life * 3.);
	if (hash(b + floor(t * 1.6 + hash(b))) > .5 && ring < .6) c = vec3(1., .92, .7);
	ALBEDO = c * .8;
}
