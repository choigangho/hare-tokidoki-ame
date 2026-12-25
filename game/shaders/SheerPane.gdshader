shader_type spatial;
// 얇은 흰 커튼을 거의 다 친 옛 나무 창. 위의 고창은 커튼이 없어 속이 어둡고, 유리에는 하늘이 비친다.
// 색은 커튼과 방의 것이고 무늬는 커튼 주름뿐이다.
uniform float head = .26;
uniform vec3 cloth_dark : source_color = vec3(.50,.55,.62);
uniform vec3 cloth_light : source_color = vec3(.78,.83,.90);
varying vec2 at;
varying vec2 wide;
varying vec2 seed;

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
	seed = vec2(hash(floor(p.xz*50.)),hash(floor(p.zx*50.)+9.));
}

void fragment() {
	float x = at.x+.010*sin(at.y*2.1+seed.x*9.);
	float fold = noise(x*13.+seed.x*40.)*.55+noise(x*34.+seed.y*30.)*.45;
	vec3 cloth = mix(cloth_dark,cloth_light,smoothstep(.1,.9,fold));
	// 가로로 접힌 단과 커튼 밑의 그늘
	cloth *= 1.-.10*smoothstep(.012,.0,abs(at.y-wide.y*.38));
	cloth *= mix(.72,1.,smoothstep(0.,.16,at.y));
	// 어떤 창은 커튼 끝이 조금 벌어져 있다.
	float gap = step(.62,seed.y)*.13*wide.x;
	float drawn = smoothstep(-.004,.010,at.x-gap);
	vec3 room = vec3(.020,.026,.034);
	float low = 1.-smoothstep(wide.y*(1.-head)-.004,wide.y*(1.-head)+.004,at.y);
	ALBEDO = mix(room,cloth,drawn*low);
	ROUGHNESS = .10;
	SPECULAR = .55;
}
