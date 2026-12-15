shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 point;
varying flat float pattern;
void vertex() {
	point = VERTEX;
	pattern = mod(float(INSTANCE_ID),5.);
	float bend = smoothstep(.0,.115,-VERTEX.x);
	VERTEX.z += sin(TIME*7.8+float(INSTANCE_ID)*2.4+VERTEX.x*25.)*.026*bend;
}
void fragment() {
	vec3 p = point;
	float glint = smoothstep(.008,.022,p.y);
	vec3 tint = vec3(.98,.135,.018);
	float patch = sin(p.x*103.+pattern)+.44*sin(p.y*127.+p.x*58.);
	if (pattern==1. || pattern==4.) {
		tint = mix(vec3(.99,.86,.63),vec3(.98,.07,.012),smoothstep(-.1,.12,patch));
	} else if (pattern==2.) {
		tint = vec3(.99,.405,.052);
	} else if (pattern==3.) {
		tint = mix(vec3(.047,.076,.085),vec3(.72,.15,.032),smoothstep(.67,1.,patch));
	}
	tint = mix(tint,vec3(1.,.76,.38),.36*step(.32,COLOR.g));
	tint *= .72+.29*smoothstep(-.021,.016,p.y);
	tint += glint*vec3(.14,.084,.04);
	float eye = length(p.xy-vec2(.039,.006));
	tint = mix(tint,vec3(.012,.008,.003),1.-smoothstep(.0037,.0057,eye));
	tint += vec3(.9)*(1.-smoothstep(.0007,.0019,length(p.xy-vec2(.04,.007))));
	ALBEDO = tint;
}
