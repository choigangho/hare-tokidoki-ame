shader_type spatial;
// 유약 바른 타일
#define PART_KIND 5
// 아파트 외벽에 붙인 가로 95 mm, 세로 45 mm 타일. 상자를 늘여 만든 벽이라 그림 자리는 세계 좌표에서 잡는다.
uniform vec3 paint : source_color = vec3(.5,.37,.31);
uniform vec3 mortar : source_color = vec3(.425,.394,.370);
uniform sampler2D grime : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 place;
varying vec3 facing;

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(12.99,78.23)))*43758.5);
}

void vertex() {
	place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	facing = normalize(mat3(MODEL_MATRIX)*NORMAL);
}

void fragment() {
	bool wall = abs(facing.y)<.5;
	vec3 along = normalize(vec3(facing.z,0.,-facing.x)+vec3(1e-5,0.,0.));
	vec2 at = wall ? vec2(dot(place,along),place.y) : place.xz;
	vec2 size = vec2(.100,.050);
	vec2 p = at/size;
	p.x += .5*mod(floor(p.y),2.);
	vec2 id = floor(p);
	vec2 edge = (.5-abs(fract(p)-.5))*size;
	float px = max(.0002,length(fwidth(at)));
	float inner = min(edge.x,edge.y);
	float near = 1.-smoothstep(.012,.05,px);
	float joint = 1.-smoothstep(.0025-px*.5,.0035+px,inner);
	// 멀리서는 줄눈이 고르게 섞인 밝기만 남는다.
	joint = mix(.14,joint,near);
	// 벽돌은 한 가지 색이다. 장마다 거칠기만 조금 다르다.
	vec3 tint = paint*(1.+near*.04*(hash(id)-.5));
	float cloud = texture(grime,at*.13).r;
	if (wall) {
		ALBEDO = mix(tint,mortar,joint*.75);
	} else {
		ALBEDO = paint*(.72+.5*cloud);
	}
	// 유약 없는 벽돌이라 비스듬히 봐도 하늘빛이 뜨지 않는다.
	ROUGHNESS = mix(.80+near*.08*(hash(id+7.)-.5),.94,joint);
	SPECULAR = .18;
}
