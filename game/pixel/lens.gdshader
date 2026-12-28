shader_type spatial;
// 뷰카메라 뒤의 초점유리. 앞의 렌즈가 맺은 길 풍경이 위아래와 좌우가 뒤집혀 비친다. 가장자리로 갈수록 어둡다.
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D view : source_color, filter_nearest, repeat_disable;
uniform vec2 dots = vec2(66., 51.);
uniform float bright = 1.;

void fragment() {
	vec2 cell = floor(UV * dots);
	vec2 q = (cell + .5) / dots;
	vec3 c = textureLod(view, vec2(1.) - q, 0.).rgb;
	vec2 o = (q - .5) * vec2(1.15, 1.);
	float edge = smoothstep(.72, .16, length(o));
	float grain = fract(sin(dot(cell, vec2(12.99, 78.23))) * 43758.5) * .10 + .95;
	// 구도를 잡는 가는 눈금
	vec2 g = step(abs(fract(q * 4.) - .5), vec2(.5 / dots.x * 4., .5 / dots.y * 4.));
	ALBEDO = (c * 1.5 + vec3(.012, .015, .014)) * edge * grain * bright * mix(1., .72, max(g.x, g.y));
}
