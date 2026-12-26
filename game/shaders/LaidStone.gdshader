shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/StoneSkin.gdshaderinc"
// CarvedWall 이 쌓은 돌벽의 겉면. 통로 석축과 같은 바위 스캔과 알갱이, 정 자국, 물때를 입힌다.
// COLOR.rgb 돌빛과 물때, UV 돌마다 옮긴 자리(m, 아래가 +), UV2.x 앞으로 나온 깊이(m), UV2.y 돌 번호(0이면 틈을 메운 흙이나 모르타르)
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dent : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float metres = .62;
uniform float even = .29;
uniform vec3 tint = vec3(1.);
uniform float old = .55;
uniform float pits = .8;
varying vec3 tone;
varying vec3 place;
varying vec3 way;

void vertex() {
	tone = mix(pow((COLOR.rgb+.055)/1.055,vec3(2.4)),COLOR.rgb/12.92,lessThan(COLOR.rgb,vec3(.04045)));
	place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	way = (MODEL_MATRIX*vec4(NORMAL,0.)).xyz;
}
void fragment() {
	vec3 n = normalize(way);
	vec3 share = pow(abs(n),vec3(4.));
	share /= share.x+share.y+share.z;
	float own = UV2.y;
	float spin = own*6.283;
	mat2 roll = mat2(vec2(cos(spin),sin(spin)),vec2(-sin(spin),cos(spin)));
	vec2 shift = vec2(fract(own*7.13),fract(own*3.71));
	vec2 ax = roll*place.zy/metres+shift;
	vec2 ay = roll*place.xz/metres+shift;
	vec2 az = roll*place.xy/metres+shift;
	float light = dot(texture(rock,ax).rgb*share.x+texture(rock,ay).rgb*share.y+texture(rock,az).rgb*share.z,vec3(.3,.5,.2))/even;
	vec2 bx = texture(dent,ax).xy*2.-1.;
	vec2 by = texture(dent,ay).xy*2.-1.;
	vec2 bz = texture(dent,az).xy*2.-1.;
	bx = vec2(bx.x,-bx.y)*roll*share.x;
	by = vec2(by.x,-by.y)*roll*share.y;
	bz = vec2(bz.x,-bz.y)*roll*share.z;
	vec3 lift = vec3(by.x+bz.x,bx.y+bz.y,bx.x+by.y);

	vec2 wall_at = vec2(place.x-place.z*.6,place.y);
	float front = smoothstep(-.012,.012,UV2.x);
	float body = step(.0001,own);
	vec3 col = tone*tint*mix(1.,clamp(light,.35,2.2),.45);
	vec2 slope;
	float soot;
	float blot;
	float speck;
	stone_skin(col,vec2(UV.x,-UV.y),wall_at,own,front,old*body,pits*mix(.5,1.,body),slope,soot,blot,speck);
	// 정 자국과 물때가 앗아 간 만큼 밝기를 돌려 돌빛은 그대로 둔다.
	col *= mix(vec3(1.),vec3(1.50,1.55,1.62),body);
	// 모서리 틈에 낀 흙
	col *= mix(.60,1.,smoothstep(0.,.9,front+.25*(blot-.5)));
	slope *= mix(.3,1.,front);
	vec3 up_wall = normalize(vec3(0.,1.,0.)-n*n.y+vec3(0.,1e-4,1e-5));
	vec3 along = cross(up_wall,n);
	lift = lift*1.1-along*slope.x-up_wall*slope.y;
	ALBEDO = col;
	NORMAL = normalize((VIEW_MATRIX*vec4(n+lift,0.)).xyz);
	ROUGHNESS = .93;
	SPECULAR = .22;
	AO = mix(.5,1.,front);
	AO_LIGHT_AFFECT = .25;
}
