shader_type spatial;
render_mode cull_disabled;
// 오래된 터널과 옹벽의 콘크리트. UV 는 단면을 따라간 길이와 길 따라 잰 거리(m), UV2 는 단면 좌표다.
// kind: 0 터널 벽과 천장, 1 턱과 계단(세계 좌표), 2 인도, 3 옹벽과 어귀
// 비에 젖어 짙어진 정도. 달빛만 있는 장면에서는 낮춘다.
uniform float tone = 1.;
uniform int kind = 0;
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bump : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 at;
varying vec3 way;

float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float value(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
float cloud(vec2 p) { return value(p)*.5+value(p*2.03+5.)*.27+value(p*4.1+9.)*.15+value(p*8.3)*.08; }

void vertex() {
	at = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	way = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment() {
	vec2 q = UV.yx;
	float high = UV2.y;
	if (kind==1) {
		vec3 a = abs(way);
		q = a.y>.6 ? at.xz : (a.x>a.z ? at.zy : at.xy);
		high = at.y;
	}
	if (kind==3) q = vec2(UV.y>40. ? UV.y : UV2.x,UV2.y);
	vec3 c = texture(stone,q*.31).rgb*.55+texture(stone,q*.83+.3).rgb*.45;
	c = mix(vec3(dot(c,vec3(.33))),c,.4)*vec3(.92,.91,.87)*(.80+.40*cloud(q*.55+11.));
	float r = .82;
	vec3 n = mix(texture(bump,q*.45).rgb,texture(bump,q*2.1).rgb,.4);
	if (kind==0) {
		// 이어 친 자리마다 가는 틈, 그 둘레로 배어 나온 물과 흰 석회
		float span = q.x/10.5;
		float ring = floor(span+.5);
		float d = abs(span-ring)*10.5;
		float w = max(fwidth(q.x),.004);
		float wild = cloud(vec2(q.y*.9,ring*7.3));
		float leak = smoothstep(.50,.72,wild)*step(.35,hash(vec2(ring,3.)));
		float wet = leak*(1.-smoothstep(.05,.55+.5*cloud(q*1.7),d));
		float lime = leak*smoothstep(.40,.62,cloud(vec2(q.x*7.,q.y*1.2)+ring))*(1.-smoothstep(.0,.32,d));
		// 거푸집 널 자국
		c *= .93+.07*step(.03,abs(fract(q.y/.9)-.5)*.9)+.05*(hash(vec2(floor(q.y/.9),ring))-.5);
		// 천장은 그을음, 아래는 튄 흙물
		c *= mix(1.,.42,smoothstep(3.2,5.6,high+.5*cloud(q*.5)));
		c = mix(c,c*vec3(.50,.45,.38),(1.-smoothstep(.75,1.9,high-.5*cloud(q*1.1)))*.8);
		// 덧바른 자리
		vec2 cell = floor(vec2(q.x/5.3,q.y/2.4));
		vec2 p = abs(fract(vec2(q.x/5.3,q.y/2.4))-.5);
		float patch_ = step(.80,hash(cell))*step(p.x,.24+.1*hash(cell+3.))*step(p.y,.30);
		c = mix(c,vec3(.30,.30,.28)*(.8+.3*cloud(q*3.)),patch_*.6);
		// 금
		float crack = abs(q.y*.35+cloud(vec2(q.x*.35,2.))*3.2-2.4+.12*cloud(q*4.));
		c *= mix(1.,.45,(1.-smoothstep(.0,.006+w*.4,crack))*smoothstep(.45,.6,cloud(q*.4+3.)));
		c = mix(c,c*.34,wet);
		r = mix(r,.22,wet);
		c = mix(c,vec3(.52,.51,.46),lime*.75);
		c *= mix(1.,.18,1.-smoothstep(.010,.018+w,d));
	} else if (kind==2) {
		float w = max(fwidth(q.x),.004);
		float cut = abs(fract(q.x/2.)-.5)*2.;
		c *= mix(.25,1.,smoothstep(.006,.012+w,1.-cut))*(.62+.5*cloud(q*1.3));
		// 벽 쪽에 쌓인 먼지, 옆면의 검은 바퀴 자국
		c = mix(c,vec3(.16,.14,.115),smoothstep(.45,.0,UV.x)*.6);
		float face = smoothstep(.70,.60,high)*step(-3.32,UV2.x);
		c = mix(c,c*.40,face*smoothstep(.35,.65,cloud(vec2(q.x*.35,high*5.))));
	} else if (kind==3) {
		float drip = cloud(vec2(q.x*2.3,q.y*.22));
		c *= mix(1.,.36,smoothstep(.42,.70,drip)*smoothstep(-.5,3.,high));
		float moss = smoothstep(.45,.70,cloud(q*.8+9.))*(1.-smoothstep(.4,2.6,high-1.4*cloud(q*.6)));
		c = mix(c,vec3(.060,.075,.030),moss*.8);
		float w = max(fwidth(q.x),.004);
		c *= mix(.3,1.,smoothstep(.008,.016+w,abs(fract(q.x/5.)-.5)*5.));
		r = .7;
	} else {
		c *= .55+.6*cloud(q*1.4);
	}
	ALBEDO = c*tone;
	ROUGHNESS = r;
	SPECULAR = .4;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = .8;
}
