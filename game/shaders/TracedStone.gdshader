shader_type spatial;
#include "res://shaders/StoneSkin.gdshaderinc"
// 돌 하나하나를 따로 쌓은 낡은 화강암 석축. TracedWall.gd 가 쓴다.
// COLOR.rgb 돌빛, COLOR.a 앞으로 나온 깊이, UV 벽 위의 자리(m), UV2.x 모서리에서 안쪽 3cm까지 0~1(-1이면 틈), UV2.y 돌 번호
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dent : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float metres = .62;
uniform float even = .29;
uniform float old = .5;
// 회반죽이 덮은 정도와 그 그림이 놓인 자리(왼쪽 아래, 크기)
uniform sampler2D lime_map : hint_default_black, filter_linear, repeat_disable;
uniform vec4 lime_box = vec4(0.,0.,1.,1.);
uniform float pits = .5;
varying vec3 tone;
varying vec3 out_way;
varying float deep;
varying vec3 place;

void vertex() {
	tone = mix(pow((COLOR.rgb+.055)/1.055,vec3(2.4)),COLOR.rgb/12.92,lessThan(COLOR.rgb,vec3(.04045)));
	out_way = NORMAL;
	deep = COLOR.a*.5;
	place = VERTEX;
}
void fragment() {
	vec3 n = normalize(out_way);
	vec3 share = pow(abs(n),vec3(4.));
	share /= share.x+share.y+share.z;
	float spin = UV2.y*6.283;
	mat2 roll = mat2(vec2(cos(spin),sin(spin)),vec2(-sin(spin),cos(spin)));
	vec2 shift = vec2(fract(UV2.y*7.13),fract(UV2.y*3.71));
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

	// 깊이만큼 자리를 옮겨 읽어 옆면에서 무늬가 늘어나지 않게 한다.
	vec2 at = UV+shift*3.+vec2(.05,.4)*deep;
	vec3 col = tone*mix(1.,clamp(light,.35,2.2),.45);
	vec2 slope;
	float soot;
	float blot;
	float grain;
	stone_skin(col,at,UV,UV2.y,UV2.x,old,pits,slope,soot,blot,grain);
	// 모서리 틈에 낀 흙
	float inside = UV2.x;
	col *= mix(.16,1.,smoothstep(-.38,.03,inside))*mix(.62,1.,smoothstep(-.02,.22,inside+.2*(blot-.5)));
	slope *= smoothstep(-.1,.02,inside);
	if (inside<-.5) {
		col = tone*(.55+.9*blot)*(.75+.5*grain);
		lift *= .5;
		slope *= .5;
	}
	// 회반죽은 돌 위로 번져 너덜너덜하게 끝나고, 돌과 돌 사이에는 흙손으로 그은 줄이 남는다.
	float spread = texture(lime_map,(UV+(vec2(heap(UV*31.),heap(UV*31.+50.))-.5)*.035-lime_box.xy)/lime_box.zw).r;
	float paste = smoothstep(.40,.52,spread+(cloud(UV*95.)-.5)*.22);
	vec3 lime = vec3(.36,.355,.325)*(.60+.75*heap(UV*13.))*(.82+.36*grain)*mix(1.,.75,soot);
	if (inside>-.5) {
		lime *= mix(.5,1.,smoothstep(-.05,.16,inside+.12*(cloud(UV*40.)-.5)));
	}
	col = mix(col,lime,paste);
	lift *= mix(1.,.3,paste);
	slope *= mix(1.,.3,paste);
	vec3 up_wall = normalize(vec3(0.,1.,0.)-n*n.y);
	vec3 along = cross(up_wall,n);
	lift = lift*1.1-along*slope.x-up_wall*slope.y;
	ALBEDO = col;
	NORMAL = normalize(mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*(n+lift));
	ROUGHNESS = .93;
	SPECULAR = .22;
	AO = mix(.45,1.,smoothstep(-.1,.35,inside+paste));
	AO_LIGHT_AFFECT = .25;
}
