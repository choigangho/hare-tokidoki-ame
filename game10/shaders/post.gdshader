shader_type canvas_item;
// 필름 색(감독 apply_sky): 이득(따뜻하게)·바램(검정 뜸)·비네트·그레인·가장자리 색 번짐.
// 채도·대비·노출은 Environment 가 맡음. 2036(디지털)은 grain·fringe 0, vignette 0.25.

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec3 gain = vec3(1.0);
uniform vec3 offset = vec3(0.0);
uniform float vignette = 0.25;
uniform float grain = 0.0;
uniform float fringe = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - 0.5;
	vec3 col;
	if (fringe > 0.001) {
		vec2 o = c * 0.0035 * fringe;
		col = vec3(texture(screen, uv + o).r, texture(screen, uv).g, texture(screen, uv - o).b);
	} else {
		col = texture(screen, uv).rgb;
	}
	col = col * gain + offset;
	float v = 1.0 - vignette * smoothstep(0.25, 0.85, length(c * vec2(1.1, 1.0)) * 1.25);
	col *= v;
	if (grain > 0.001) {
		float n = hash(uv * vec2(1931.0, 1777.0) + fract(TIME * 7.13)) - 0.5;
		float lum = dot(col, vec3(0.3, 0.59, 0.11));
		col += n * grain * 0.09 * mix(1.6, 0.7, lum);
	}
	COLOR = vec4(col, 1.0);
}
