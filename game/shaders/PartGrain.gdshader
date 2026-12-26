shader_type spatial;
// 색만 칠한 구조재(Structure.gd 의 상자와 관)에 재료의 결을 준다. 칠한 색의 평균은 그대로 두고 요철과 거칠기, 비침만 달라진다.
// 결은 부재의 긴 쪽을 따라가고, 부재마다 그림의 다른 자리를 읽어 나란히 놓은 널이 똑같아 보이지 않는다.
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dents : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D marks : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 paint : source_color;
// 그림 한 장이 덮는 길이(m). x 가 결의 방향이다.
uniform vec2 span = vec2(1.);
// 널 그림에서 이음매가 없는 널 한 장의 자리(시작, 폭). 그 안을 접어 읽어 부재 하나에 널 이음매가 생기지 않는다.
uniform vec2 board = vec2(0.,1.);
uniform float dent_depth = 1.;
// 그림의 밝고 어두운 자리가 색에 비치는 정도
uniform float shade = .2;
uniform float gloss = .8;
uniform float gloss_swing = .5;
uniform float shine = .4;
uniform float metal = 0.;
// 1 이면 부재가 바뀌어도 무늬가 이어진다(벽처럼 여러 상자로 나눈 면)
uniform bool joined_up = false;
varying vec2 at;
varying vec3 along;
varying vec3 across;

void vertex() {
	vec3 extent = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 local = VERTEX*extent;
	vec3 n = abs(NORMAL);
	vec3 face = normalize(mat3(MODEL_MATRIX)*(NORMAL/(extent*extent)));
	if (joined_up) {
		vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		along = abs(face.y)>.7 ? vec3(1.,0.,0.) : normalize(vec3(face.z,0.,-face.x));
		across = cross(face,along);
		at = vec2(dot(p,along),dot(p,across));
	} else {
		vec3 long_way = extent.x>=extent.y && extent.x>=extent.z ? vec3(1.,0.,0.) : extent.y>=extent.z ? vec3(0.,1.,0.) : vec3(0.,0.,1.);
		if (dot(long_way,n)>.7) {
			// 마구리
			long_way = n.x>.7 ? vec3(0.,1.,0.) : vec3(1.,0.,0.);
		}
		// 결을 가로지르는 쪽. 남은 두 축 가운데 면을 덜 마주 보는 것이라 둥근 관에서도 정해진다.
		vec3 rest = vec3(1.)-long_way;
		vec3 side = rest.x<.5 ? (n.y<n.z ? vec3(0.,1.,0.) : vec3(0.,0.,1.)) : rest.y<.5 ? (n.x<n.z ? vec3(1.,0.,0.) : vec3(0.,0.,1.)) : (n.x<n.y ? vec3(1.,0.,0.) : vec3(0.,1.,0.));
		vec2 seed = fract(sin(vec2(dot(floor(MODEL_MATRIX[3].xyz*50.),vec3(12.99,78.23,37.72)),dot(floor(MODEL_MATRIX[3].zxy*50.),vec3(39.35,11.14,83.16))))*4375.85);
		at = vec2(dot(local,long_way),dot(local,side))+seed*span;
		along = normalize(mat3(MODEL_MATRIX)*long_way);
		across = normalize(mat3(MODEL_MATRIX)*side);
	}
}

void fragment() {
	vec2 uv = at/span;
	float turned = 1.;
	if (board.y<1.) {
		float fold = fract(uv.y/board.y*.5)*2.;
		turned = fold>1. ? -1. : 1.;
		uv.y = board.x+board.y*(fold>1. ? 2.-fold : fold);
	}
	float mean = max(dot(textureLod(skin,vec2(.5),12.).rgb,vec3(.333)),.02);
	float tone = dot(texture(skin,uv).rgb,vec3(.333))/mean;
	vec2 dent = (texture(dents,uv).rg*2.-1.)*dent_depth;
	// 패인 자리는 무디고 닳은 자리는 매끈하다.
	float worn = texture(marks,uv).g-textureLod(marks,vec2(.5),12.).g+(1.-tone)*.5;
	vec3 lean = along*dent.x+across*dent.y*turned;
	NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(lean,0.)).xyz);
	ALBEDO = paint*clamp(mix(1.,tone,shade),.5,1.5);
	ROUGHNESS = clamp(gloss+worn*gloss_swing,min(gloss,.12),.97);
	SPECULAR = shine;
	METALLIC = metal;
}
