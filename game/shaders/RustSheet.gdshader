shader_type spatial;
// 세로 골판 함석. 칠이 남은 주황빛 골과 검붉게 삭은 자리가 장마다 섞이고, 녹물이 아래로 길게 흐른다.
uniform vec3 paint : source_color = vec3(.49,.265,.13);
uniform vec3 rust : source_color = vec3(.27,.120,.062);
uniform float decay = .58;
varying vec3 place;
varying vec3 facing;

float pin(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
float mist(vec2 p) {
	vec2 q = floor(p),t = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(pin(q),pin(q+vec2(1.,0.)),t.x),mix(pin(q+vec2(0.,1.)),pin(q+1.),t.x),t.y);
}

void vertex() {
	place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	facing = normalize(mat3(MODEL_MATRIX)*NORMAL);
}

void fragment() {
	vec3 along = normalize(vec3(facing.z,0.,-facing.x)+vec3(1e-4,0.,0.));
	vec2 p = vec2(dot(place,along),place.y);
	float px = fwidth(p.x);
	float clear = 1.-smoothstep(.012,.05,px);
	// 골 하나 7.6 cm, 함석 한 장 68 cm
	float wave = p.x/.076*TAU;
	float sheet = floor(p.x/.684);
	float old = decay+.55*(pin(vec2(sheet,floor(p.y/1.83)))-.5);
	float run = mist(vec2(p.x*9.,p.y*.55))*.55+mist(vec2(p.x*31.,p.y*1.3))*.25+mist(p*vec2(3.,2.2))*.2;
	float eaten = smoothstep(.0,.36,run-1.+old+.12);
	vec3 tone = mix(paint*(.82+.36*mist(p*vec2(26.,3.))),rust*(.7+.8*mist(p*vec2(40.,17.))),eaten);
	// 삭은 자리 가장자리에 밝은 녹이 핀다.
	tone += vec3(.09,.030,.005)*smoothstep(.0,.35,eaten)*(1.-smoothstep(.35,.9,eaten))*.8;
	tone *= 1.-.22*clear*(.5-.5*cos(wave));
	float lap = 1.-smoothstep(.006,.014+px,abs(fract(p.x/.684)-.5)*.684);
	tone *= 1.-.4*lap*clear;
	vec3 n = facing;
	if (abs(facing.y)<.5) {
		n = normalize(facing+along*sin(wave)*.62*clear);
	}
	NORMAL = normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
	ALBEDO = tone;
	ROUGHNESS = mix(.66,.94,eaten);
	SPECULAR = .3;
}
