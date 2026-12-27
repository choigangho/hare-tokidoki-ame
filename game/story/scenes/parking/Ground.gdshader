shader_type spatial;
// 비 그친 주차장 아스팔트. 흰 선, 물웅덩이, 번지는 피를 세계 좌표로 그린다.
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bump : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// 흰 선이 시작하는 자리(z), 끝나는 자리, 칸 폭, 첫 선(x)
uniform vec4 bays = vec4(-2.5,2.55,2.6,1.3);
// 피: 가운데(x, z), 반지름, 흐르는 방향(라디안)
uniform vec4 blood = vec4(0.);
varying vec3 at;

float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float value(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
float cloud(vec2 p) { return value(p)*.5+value(p*2.03+5.)*.27+value(p*4.1+9.)*.15+value(p*8.3)*.08; }

void vertex() { at = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }

void fragment() {
	vec2 p = at.xz;
	vec3 c = texture(stone,p*.42).rgb*mix(.85,1.15,cloud(p*.35+3.));
	c = mix(c,texture(stone,p*.16+.37).rgb,.35);
	vec3 n = mix(texture(bump,p*.42).rgb,texture(bump,p*1.9).rgb,.35);
	float grain = value(p*160.);
	// 흰 선
	float line = abs(fract((p.x-bays.w)/bays.z+.5)-.5)*bays.z-.055;
	line = max(line,max(bays.x-p.y,p.y-bays.y));
	float w = max(fwidth(p.x),.002);
	float paint = (1.-smoothstep(-w,w,line))*smoothstep(.36,.56,cloud(p*5.)+.22*grain);
	c = mix(c*.62,vec3(.60,.59,.55)*(.75+.35*cloud(p*9.)),paint*.88);
	// 낮은 자리에 고인 물
	float low = cloud(p*.62+vec2(1.7,4.2))+.10*cloud(p*3.1);
	float pool = smoothstep(.600,.640,low);
	float damp = smoothstep(.40,.60,low);
	c *= mix(.80,.52,damp);
	c = mix(c,c*.45,pool);
	float r = mix(.60,.34,damp)+.12*(grain-.5);
	r = mix(r,.035,pool);
	n = mix(n,vec3(.5,.5,1.),pool*.97);
	// 피는 웅덩이에 닿으면 풀어진다.
	if (blood.z>0.) {
		vec2 q = p-blood.xy;
		float s = sin(blood.w);
		float k = cos(blood.w);
		q = vec2(k*q.x+s*q.y,-s*q.x+k*q.y);
		q.x *= q.x>0. ? .55 : 1.3;
		float d = length(q)+(cloud(p*11.)-.5)*.09-blood.z;
		float red = 1.-smoothstep(-.006,.006,d);
		c = mix(c,vec3(.050,.0045,.0035),red*.95);
		r = mix(r,.07,red);
		n = mix(n,vec3(.5,.5,1.),red*.9);
	}
	ALBEDO = c;
	ROUGHNESS = r;
	SPECULAR = .5;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = .9;
}
