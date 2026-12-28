shader_type spatial;
// 대사. 어두운 유리 같은 얇은 띠가 옆으로 열리고 글자가 한 자씩 떠올랐다가, 점으로 흩어지며 사라진다.
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
#include "res://pixel/fold.gdshaderinc"
uniform sampler2D art : filter_linear_mipmap;
uniform vec2 dots = vec2(200., 40.);
// 글자가 시작하는 자리와 끝나는 자리, 글자 수
uniform vec3 line = vec3(.1, .9, 6.);
// 말하기 시작한 뒤 지난 시간, 머무는 시간(초)
instance uniform vec2 when = vec2(-1., 2.4);
void vertex() { VERTEX = (inverse(MODEL_MATRIX) * vec4(folded((MODEL_MATRIX * vec4(VERTEX, 1.)).xyz), 1.)).xyz; }
void fragment() {
	float t = when.x;
	if (t < 0. || t > when.y + .5) discard;
	vec2 n = floor(UV * dots);
	vec3 c = texture(art, UV).rgb;
	float open_ = smoothstep(0., .28, t);
	if (abs(UV.x - .5) > .5 * open_ || c.g + c.b < .3) discard;
	if (smoothstep(when.y, when.y + .5, t) > hash(floor(n / 2.)) * .98 + .01) discard;
	// 글자는 앞에서부터 한 자씩 나타난다.
	float seat = floor(clamp((UV.x - line.x) / (line.y - line.x), 0., .999) * line.z);
	float ink = smoothstep(0., .18, t - .24 - seat * .085) * c.r;
	ALBEDO = mix(vec3(.022, .013, .012), vec3(.80, .66, .46), ink) + vec3(1.2, .72, .30) * c.g;
	ALPHA = max(max(ink, c.g), .90);
}
