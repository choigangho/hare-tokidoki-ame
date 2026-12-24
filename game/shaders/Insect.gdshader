shader_type spatial;
// 잠자리와 나비의 몸과 날개. 날갯짓은 관절을 축으로 꼭짓점을 돌려 만든다.
render_mode cull_disabled;
uniform bool glassy = false;        // 잠자리의 비치는 날개
uniform vec3 spot : source_color = vec3(.3,.1,.05);
uniform float phase = 0.;           // 날갯짓의 때(라디안). Swarm.gd가 준다
uniform float lift = 0.;            // 가운데 각도(라디안)
uniform float swing = 0.;           // 흔들리는 폭(라디안)
varying vec3 tint;
varying flat float wing;

void vertex() {
	tint = COLOR.rgb;
	wing = UV2.x;
	if (wing>.5) {
		float side = mod(wing,2.)>.5 ? -1. : 1.;
		float hind = wing>2.5 ? 1. : 0.;
		// 잠자리는 앞뒤 날개가 엇갈려 치고 나비는 함께 친다
		float late = glassy ? hind*2.4 : hind*.35;
		float a = lift+swing*sin(phase-late-UV.x*.5);
		float r = max(0.,UV2.y-.0012);
		float s = sin(a);
		float c = cos(a);
		VERTEX = vec3(sign(VERTEX.x)*(.0012+r*c),VERTEX.y+r*s,VERTEX.z);
		NORMAL = normalize(vec3(-sign(VERTEX.x)*s*NORMAL.y,NORMAL.y*c,NORMAL.z));
	}
}

float line(float d,float wide) {
	return smoothstep(wide+fwidth(d),wide,abs(d));
}

void fragment() {
	vec3 c = tint;
	float rough = .5;
	if (wing>.5 && glassy) {
		vec2 p = UV;
		// 굵은 세로맥과 그 사이의 잔 그물맥
		float vein = line(p.y-.02,.022)+line(p.y-.17,.016);
		for (int k = 0; k<4; k++) {
			vein += line(p.y-(.34+.17*float(k))-.10*(p.x-.5)*float(k-1),.009);
		}
		vec2 q = vec2(p.x*34.,p.y*9.);
		q.x += .5*mod(floor(q.y),2.);
		vec2 f = abs(fract(q)-.5);
		vein = max(vein,smoothstep(.42,.49,max(f.x,f.y))*.55);
		float mark = step(.80,p.x)*step(p.x,.89)*step(p.y,.17);
		float edge = smoothstep(.965,.99,max(p.x,p.y));
		float shine = pow(max(1.-abs(dot(NORMAL,VIEW)),0.),2.);
		c = mix(tint,vec3(.10,.07,.05),clamp(vein+edge,0.,1.)*.85);
		c = mix(c,spot,mark);
		c = mix(c,.5+.5*cos(6.283*(p.x*1.4+p.y*.8+vec3(0.,.33,.67))),shine*.25*(1.-vein));
		ALPHA = clamp(.16+.34*shine+.62*clamp(vein+edge,0.,1.)+mark,0.,.95);
		rough = .18;
	} else if (wing>.5) {
		// 나비 날개의 맥과 비늘가루
		float vein = 0.;
		for (int k = 0; k<6; k++) {
			vein = max(vein,line(UV.y-(.08+.17*float(k)),.007)*smoothstep(.1,.3,UV.x));
		}
		c *= 1.-.22*vein;
		c *= .94+.12*fract(sin(dot(floor(UV*vec2(160.,90.)),vec2(12.9,78.2)))*43758.5);
		rough = .8;
		BACKLIGHT = c*.5;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = wing>.5 ? .3 : .5;
}
