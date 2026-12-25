shader_type spatial;
// 허리 높이까지 붙인 작은 타일. 풀빛과 크림빛 조각이 한 칸씩 엇갈리고, 장마다 유약 빛이 다르다.
uniform vec3 green : source_color = vec3(.24,.27,.08);
uniform vec3 cream : source_color = vec3(.62,.58,.45);
varying vec3 place;
varying vec3 facing;

float pin(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}

void vertex() {
	place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	facing = normalize(mat3(MODEL_MATRIX)*NORMAL);
}

void fragment() {
	vec2 p = vec2(abs(facing.x)>.7 ? place.z : place.x,place.y);
	vec2 size = vec2(.108,.054);
	float row = floor(p.y/size.y);
	vec2 q = vec2(p.x/size.x+.5*mod(row,2.),p.y/size.y);
	vec2 id = floor(q);
	vec2 rim = min(fract(q),1.-fract(q))*size;
	float px = length(fwidth(p));
	float clear = 1.-smoothstep(.012,.035,px);
	float joint = (1.-smoothstep(.0025,.0045+px*.7,min(rim.x,rim.y)))*clear;
	float shade = pin(id);
	vec3 glaze = mix(green*(.6+1.1*shade),cream*(.85+.25*shade),step(.5,fract(id.x*.5+floor(row*.5)*.5)));
	glaze = mix((green+cream)*.5,glaze,mix(.35,1.,clear));
	ALBEDO = mix(glaze,vec3(.40,.37,.30),joint*.8);
	ROUGHNESS = mix(.22,.9,joint);
	SPECULAR = .45;
}
