shader_type spatial;
// 오래된 집의 유리창. 안쪽에 레이스 커튼이 창마다 다른 만큼 쳐져 있고, 유리에는 하늘이 옅게 비친다.
varying vec2 at;
varying vec2 wide;
varying vec3 seed;

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.55);
}
float noise(float x) {
	float f = fract(x);
	return mix(hash(vec2(floor(x),1.)),hash(vec2(floor(x)+1.,1.)),f*f*(3.-2.*f));
}

void vertex() {
	wide = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	at = (VERTEX.xy+.5)*wide;
	vec3 p = MODEL_MATRIX[3].xyz;
	seed = vec3(hash(floor(p.xz*50.)),hash(floor(p.zx*50.)+9.),hash(floor(p.xy*50.)+17.));
}

void fragment() {
	// 커튼 주름. 아래로 갈수록 조금씩 벌어진다.
	float x = at.x+.012*sin(at.y*2.3+seed.x*9.);
	float fold = noise(x*17.+seed.x*40.)*.6+noise(x*41.+seed.y*30.)*.4;
	float open = mix(.0,.42,step(.55,seed.y))*wide.x;
	float side = step(.5,seed.z);
	float edge = mix(at.x,wide.x-at.x,side)-open-.02*sin(at.y*5.+seed.x*6.);
	float cloth = smoothstep(-.004,.012,edge);
	vec3 lace = mix(vec3(.17,.185,.20),vec3(.50,.52,.53),smoothstep(.15,.85,fold));
	lace *= mix(1.,.72,smoothstep(.72,1.,at.y/wide.y));
	vec3 room = vec3(.020,.024,.028);
	ALBEDO = mix(room,lace,cloth);
	ROUGHNESS = .10;
	SPECULAR = .6;
}
