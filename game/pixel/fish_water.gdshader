shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float now;
uniform bool surface;
void fragment(){
	vec2 p=floor(UV*vec2(180.,84.))/vec2(180.,84.);
	float t=now;
	float w=sin(38.*p.y+sin(19.*p.x+t)*1.8+t*2.)+sin(13.*p.x+11.*p.y-t*1.4);
	float gleam=smoothstep(1.66,1.97,w);
	float stripe=smoothstep(.94,.998,sin(12.*p.x+1.7*p.y));
	float edge=pow(1.-abs(dot(NORMAL,VIEW)),3.);
	ALBEDO=vec3(.36,.84,.85);
	ALPHA=surface?.12+.48*gleam+.19*edge:.028+.053*stripe+.16*edge+.12*gleam*step(p.y,.12);
}
