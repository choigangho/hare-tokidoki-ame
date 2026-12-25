shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_disabled;
// 차도의 금과 메움재. 띠의 가장자리를 흐려 비스듬히 볼 때 점선으로 끊기지 않게 한다.
// UV.x 는 길을 따라간 거리(m), UV.y 는 띠 가운데에서 잰 폭(-1~1)이다.
uniform vec3 tint : source_color = vec3(.1);
uniform float strength = .92;

float pin(float x) {
	return fract(sin(x*127.1)*43758.5453);
}

void fragment() {
	float cell = UV.x*23.;
	float ragged = mix(pin(floor(cell)),pin(floor(cell)+1.),smoothstep(0.,1.,fract(cell)));
	float sway = mix(pin(floor(cell*.6)+91.),pin(floor(cell*.6)+92.),smoothstep(0.,1.,fract(cell*.6)));
	float side = abs(UV.y+.36*(sway-.5));
	float px = fwidth(UV.y);
	float edge = .42+.30*ragged;
	// 화소보다 가늘어지면 색을 옅게 해 굵기를 지킨다.
	ALPHA = strength*(1.-smoothstep(edge-.12,edge+.16+px*.5,side))*clamp(1.6/max(px,.001),.0,1.);
	ALBEDO = tint;
	ROUGHNESS = .95;
	SPECULAR = .2;
}
