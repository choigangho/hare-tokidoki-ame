shader_type spatial;
// 1970년대 집의 작은 외장 벽돌. 한 장 21×6 cm, 장마다 구운 빛이 다르고 줄눈은 옅은 회색이다. 자리는 세계 좌표에서 잡는다.
uniform vec3 tint : source_color = vec3(.7,.55,.37);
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
	vec2 p = vec2(abs(facing.x)>.7 ? place.z : place.x,place.y);
	vec2 size = vec2(.215,.068);
	float row = floor(p.y/size.y);
	vec2 q = vec2(p.x/size.x+.5*mod(row,2.),p.y/size.y);
	vec2 id = floor(q);
	vec2 rim = min(fract(q),1.-fract(q))*size;
	float px = length(fwidth(p));
	float clear = 1.-smoothstep(.012,.040,px);
	float joint = (1.-smoothstep(.0035,.0055+px*.7,min(rim.x,rim.y)))*clear;
	float shade = mix(.5,pin(id),clear);
	vec3 clay = tint*(.70+.62*shade);
	clay = mix(clay,tint*vec3(.78,.62,.52),step(.90,pin(id+7.3))*clear*.7);
	clay *= .92+.16*mist(p*90.)*clear+.06*mist(p*7.);
	// 창 밑과 처마에서 흘러내린 때
	float wash = mist(vec2(p.x*5.,p.y*.45))*.6+mist(vec2(p.x*17.,p.y*.9))*.4;
	clay *= 1.-.26*smoothstep(.52,.86,wash);
	ALBEDO = mix(clay,vec3(.47,.43,.35),joint*.8);
	ROUGHNESS = mix(.62,.92,joint);
	SPECULAR = .3;
}
