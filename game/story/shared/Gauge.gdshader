shader_type spatial;
render_mode unshaded;
// 속도계와 회전계. 글자 대신 눈금만 있다.
uniform float speed = 0.;
uniform float bright = 1.;
float dial(vec2 p,float k,inout vec3 c) {
	float r = length(p);
	float a = atan(p.x,p.y);
	float sweep = 2.2;
	float w = fwidth(r);
	float inside = step(abs(a),sweep+.02);
	float t = (a+sweep)/(2.*sweep);
	float tick = smoothstep(.10,.0,abs(fract(t*9.+.5)-.5)*2.)*step(.76,r)*step(r,.93);
	float small = smoothstep(.10,.0,abs(fract(t*45.+.5)-.5)*2.)*step(.86,r)*step(r,.93);
	c += vec3(.85,.90,.85)*inside*(tick+.5*small);
	c += vec3(.30,.36,.34)*(1.-smoothstep(.0,w*1.5,abs(r-.97)));
	float na = -sweep+2.*sweep*k;
	vec2 d = vec2(sin(na),cos(na));
	float on = dot(p,d);
	float off = abs(p.x*d.y-p.y*d.x);
	float needle = (1.-smoothstep(.018,.018+w,off))*step(-.12,on)*step(on,.86);
	c = mix(c,vec3(1.6,.32,.10),needle);
	c = mix(c,vec3(.03),1.-smoothstep(.12,.12+w,r));
	return inside;
}
void fragment() {
	vec2 p = (UV-.5)*vec2(.33,-.115)/.052;
	vec3 c = vec3(.004);
	dial(p-vec2(-1.35,0.),speed/180.,c);
	dial(p-vec2(1.35,0.),.12+speed/420.,c);
	ALBEDO = c*bright*.55;
}
