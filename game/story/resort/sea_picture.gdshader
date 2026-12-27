shader_type spatial;
// 벽에 거는 바다 그림. 수평선과 물결을 붓으로 겹쳐 칠한 모양.
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float seed = 0.;
uniform float horizon = .42;

void fragment() {
	vec2 p = vec2(UV.x * 2.4 + seed, UV.y);
	float brush = texture(grain, p * vec2(.35, 2.6)).r;
	float broad = texture(grain, p * vec2(.18, .7) + .3).r;
	float y = UV.y + (brush - .5) * .05;
	vec3 sky = mix(vec3(.62, .68, .66), vec3(.84, .73, .56), smoothstep(.05, horizon, y));
	sky = mix(sky, vec3(.9, .86, .78), smoothstep(.5, .75, broad) * .7);
	float down = (y - horizon) / (1. - horizon);
	vec3 sea = mix(vec3(.24, .42, .46), vec3(.05, .15, .23), clamp(down * 1.2, 0., 1.));
	float crest = texture(grain, vec2(p.x * .5 + down, pow(max(down, 0.), .6) * 3.)).r;
	sea = mix(sea, vec3(.72, .77, .72), smoothstep(.6, .78, crest) * (.25 + .5 * down));
	vec3 paint = mix(sky, sea, smoothstep(horizon - .006, horizon + .006, y));
	ALBEDO = pow(paint, vec3(1.6)) * mix(.85, 1.1, brush);
	ROUGHNESS = .65;
}
