shader_type spatial;
// 아파트 외벽에 붙인 가로 95 mm, 세로 45 mm 타일. 상자를 늘여 만든 벽이라 그림 자리는 세계 좌표에서 잡는다.
uniform vec3 paint : source_color = vec3(.5,.37,.31);
uniform sampler2D grime : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
global uniform vec4 wx_wet;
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
	float lot = hash(floor(at/vec2(1.9,.9)))-.5;
	float tone = 1.+near*.34*(hash(id)-.5)+.05*lot;
	vec3 tint = paint*tone*mix(vec3(1.),vec3(1.06,.97,.90),near*step(.80,hash(id+7.)));
	float streak = texture(grime,vec2(at.x*.55,at.y*.06)).r;
	float cloud = texture(grime,at*.13).r;
	tint *= 1.-.30*smoothstep(.42,.20,streak)-.16*smoothstep(.45,.25,cloud);
	if (wall) {
		ALBEDO = mix(tint,vec3(.150,.128,.112),joint*.75);
	} else {
		ALBEDO = paint*(.72+.5*cloud);
	}
	ALBEDO *= 1.-.22*wx_wet.x;
	ROUGHNESS = mix(mix(.46,.90,joint),.30,wx_wet.x);
	SPECULAR = .45;
}
