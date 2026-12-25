shader_type spatial;
// 재료의 결(PartCoat.gdshaderinc). 밑면은 볕이 들지 않는 매끈한 강판이라 입히지 않는다.
#define PART_KIND (face.y<-.5 ? -1 : painted ? 0 : 2)
// 부재마다 끊기지 않도록 육교의 공통 좌표를 사용한다.
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform mat4 bridge_inverse;
uniform float corner;
uniform bool painted;
uniform vec3 tint : source_color;
varying vec3 p;
varying vec3 face;

void vertex() {
	mat4 axis = bridge_inverse*MODEL_MATRIX;
	p = (axis*vec4(VERTEX,1.)).xyz;
	face = normalize(mat3(axis)*NORMAL);
}

void fragment() {
	vec3 n = abs(face);
	vec2 uv = n.y>.65 ? p.xz : vec2(n.x>n.z?p.z:p.x,p.y);
	float broad = texture(grain,uv*.51).r;
	float fine = texture(grain,uv*2.74).r;
	float drip = texture(grain,uv*vec2(1.67,.16)).r;
	float grime = smoothstep(.256,.392,drip*.7+broad*.3);
	if (painted) {
		float scuff = smoothstep(.347,.415,.4*drip+.37*fine+.23*broad);
		float rust = scuff*(.30+.16*(1.-smoothstep(.045,.32,abs(p.y-9.72))));
		ALBEDO = mix(tint*(.49+fine*.91+broad*.54),vec3(.245,.092,.039),rust);
		ROUGHNESS = .58+rust*.32;
	} else {
		float side = 1.1-abs(p.z);
		if (p.x>corner) side = 1.4-abs(p.z+.25);
		float edge = 1.-smoothstep(.07,.35,side+.14*(broad-.17));
		float stain = edge*(.17+.45*grime);
		vec3 stone = tint*(.13+1.51*broad+fine*.82);
		ALBEDO = mix(stone,vec3(.084,.069,.055),stain);
		ROUGHNESS = .92;
	}
	// 밑면은 하늘빛이 들지 않는다. 사진(N241·N247)은 57~70쯤인데 맥에서 .60이면 160, .27이면 113이 나왔다. 빛의 세기에 비례하므로 70쯤이 되게 맞춘다.
	float under = smoothstep(.2,.8,-face.y);
	// 매끈한 강판이라 잔결을 빼고 넓은 얼룩만 남긴다. 이음 줄과 녹은 Bridge.gd의 grime()이 놓는다(N253 H000).
	float cloud = texture(grain,p.xz*.09).r*.6+texture(grain,p.zx*.23).r*.4;
	ALBEDO = mix(ALBEDO,tint*vec3(.089,.0865,.086)*(.82+.9*cloud),under);
	SPECULAR = mix(.5,.1,under);
}
