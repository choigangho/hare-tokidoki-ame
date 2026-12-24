shader_type spatial;
render_mode blend_mix, depth_draw_never;
uniform bool touched;
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;

float pad(vec2 p, vec2 a, vec2 b, float r) {
	vec2 v = b-a;
	float t = clamp(dot(p-a,v)/dot(v,v),0.,1.);
	return 1.-smoothstep(.51*r,r,length(p-a-t*v));
}

void fragment() {
	vec2 local = (UV-.5)*vec2(3.86,-1.41);
	vec2 p = local-vec2(.225,-.072);
	float trace = 0.;
	float grainy = texture(grain,local*5.1).r;
	if (touched && dot(p,p)<.028) {
		p = mat2(vec2(.9848,-.17365),vec2(.17365,.9848))*p;
		float pores = texture(grain,local*17.3).g;
		p += .013*vec2(grainy-.31,pores-.31);
		// 손가락의 마디와 손바닥 가운데는 유리에 닿지 않은 부분을 남긴다.
		float fingers = pad(p,vec2(-.027,.043),vec2(-.041,.102),.009);
		fingers += pad(p,vec2(-.008,.044),vec2(-.012,.116),.0096);
		fingers += pad(p,vec2(.012,.043),vec2(.016,.109),.009);
		fingers += pad(p,vec2(.03,.034),vec2(.044,.083),.008);
		fingers *= .31+.69*smoothstep(.14,.38,abs(fract((p.y+abs(p.x)*.36)*40.)-.5));
		float palm = pad(p,vec2(-.024,.007),vec2(.022,.008),.024);
		palm += pad(p,vec2(.027,.004),vec2(.015,-.039),.018);
		palm += pad(p,vec2(-.012,-.037),vec2(-.032,-.016),.019);
		palm += pad(p,vec2(-.041,-.009),vec2(-.069,.027),.011);
		palm *= .45+.55*smoothstep(.0,.012,abs(p.y-.011+2.4*p.x*p.x));
		palm += .29*pad(p,vec2(.0,-.018),vec2(.0,.01),.034);
		trace = clamp(palm*.73+fingers,0.,1.)*smoothstep(.22,.44,.47*grainy+.53*pores);
		trace *= 1.-smoothstep(.002,.005,fwidth(local.x));
	}
	float glint = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	ALBEDO = mix(vec3(.17,.28,.34),vec3(.67,.69,.68),trace);
	ROUGHNESS = .16+.39*trace;
	ALPHA = .113+.18*glint+.084*trace;
}
