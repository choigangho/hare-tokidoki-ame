shader_type spatial;
render_mode cull_disabled;
// 상점가 앞면 마감. 벽마다 정한 틀의 x(가로), y(높이)로 무늬를 이어 붙인다.
// 0 셔터, 1 흰 판재, 2 거친 미장, 3 가로 널, 4 세로 살, 5 작은 벽돌 타일, 6 세로 골함석, 7 아케이드 천장의 잔골 철판
uniform int kind;
uniform vec3 tint : source_color;
uniform mat4 wall_inverse;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
// 쇠, 나무, 시멘트, 회벽의 요철과 거칠기(PartLook.gdshaderinc). Finish.gd 가 넣고 parts_on 을 켠다.
uniform sampler2DArray parts : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float parts_on = 0.;
varying vec3 p;
varying vec3 face;
// 상점가 안으로 들어간 정도. 천장판(7)만 쓴다.
varying float inner;
#include "ArcadeDeep.gdshaderinc"

void vertex() {
	mat4 axis = wall_inverse*MODEL_MATRIX;
	inner = arcade_deep((MODEL_MATRIX*vec4(VERTEX,1.)).xz);
	p = (axis*vec4(VERTEX,1.)).xyz;
	face = normalize(mat3(axis)*NORMAL);
}

#include "res://shaders/PartLook.gdshaderinc"

float groove(float x,float pitch,float width) {
	float q = abs(fract(x/pitch)-.5)*pitch;
	float px = max(fwidth(x),.0004);
	return smoothstep(pitch*.5-width-px,pitch*.5-width*.4+px,q)*clamp(1.6-px*2.2/pitch,0.,1.);
}

void fragment() {
	vec2 q = abs(face.x)>.7 ? p.zy : p.xy;
	float broad = texture(grain,q*vec2(.31,.37)).r;
	float fine = texture(grain,q*2.9).r;
	float drip = texture(grain,q*vec2(1.9,.13)).r;
	vec3 col = tint*(.70+.62*fine+.42*broad);
	float bump = 0.;
	float lean = 0.;
	float rough = .86;
	if (kind==0) {
		float s = fract(q.y/.078);
		float show = clamp(1.5-fwidth(q.y)/.039,0.,1.);
		bump = (s-.5)*.75*show;
		col *= mix(1.,.62+.45*smoothstep(0.,.35,s),show);
		float rust = smoothstep(.36,.47,drip*.75+fine*.25)*smoothstep(1.5,.0,q.y);
		col = mix(col,vec3(.17,.115,.080),rust*.24);
		rough = .55;
	} else if (kind==1) {
		float g = max(groove(q.x+.17,.91,.006),groove(q.y+.12,.61,.006));
		col *= 1.-.62*g;
		col = mix(col,vec3(.15,.13,.11),smoothstep(.40,.52,drip)*.34);
		rough = .5;
	} else if (kind==2) {
		col *= .82+.36*texture(grain,q*7.3).r;
		col = mix(col,vec3(.14,.125,.105),smoothstep(.37,.49,drip*.8+broad*.2)*.42);
	} else if (kind==3) {
		float s = fract(q.y/.165);
		float show = clamp(1.5-fwidth(q.y)/.08,0.,1.);
		float brick = floor(q.y/.165);
		// 널 한 장은 1.8 m. 짧고 얼룩덜룩하면 벽돌로 보인다.
		col *= .90+.20*fract(sin(brick*41.3+floor(q.x/1.82+brick*.37)*17.1)*917.);
		col *= mix(1.,.5+.6*smoothstep(0.,.18,s),show);
		bump = -.18*show;
	} else if (kind==4) {
		col *= .74+.5*fract(sin(floor(q.x/.092)*31.7)*531.);
		col *= 1.-.72*groove(q.x,.092,.013);
	} else if (kind==5) {
		float row = floor(q.y/.072);
		float g = max(groove(q.y,.072,.006),groove(q.x+mod(row,2.)*.107,.214,.006));
		col *= 1.-.45*g;
		rough = .6;
	} else if (kind==6) {
		float show = clamp(1.6-fwidth(q.x)/.045,0.,1.);
		float wave = sin(q.x*TAU/.11);
		col *= mix(1.,.80+.24*wave,show)*(1.-.35*groove(q.y+.4,2.73,.008));
		lean = cos(q.x*TAU/.11)*.42*show;
		col = mix(col,vec3(.19,.12,.075),smoothstep(.40,.52,drip*.7+broad*.3)*.35);
		rough = .52;
	} else if (kind==7) {
		// 5.5 cm 마다 얕은 골, 2 m 마다 판 이음매. 유리 쪽 위로 갈수록 빗물이 샌 자국이 남았다.
		col = tint*(.86+.20*fine+.22*broad);
		float seam = groove(q.x+.31,2.,.007);
		col *= 1.-.34*groove(q.x,.055,.009);
		col *= 1.-.55*seam;
		float leak = smoothstep(.40,.56,texture(grain,vec2(q.x*.42,q.y*.09)).r);
		col = mix(col,col*vec3(.74,.64,.50),leak*.55);
		// 안쪽 천장은 묵은 때로 누런 베이지색이 돈다(N222 H045·H090).
		col *= mix(vec3(1.),vec3(.80,.75,.65),inner);
		rough = .62;
	}
	// 바닥에서 튄 물자국
	col *= mix(.72,1.,smoothstep(-.2,.42,q.y+broad*.3));
	ALBEDO = col;
	ROUGHNESS = rough;
	if (parts_on>0.) {
		// 셔터와 판재, 함석은 쇠, 널과 살은 나무, 벽돌 타일은 시멘트, 미장은 회벽
		float made = kind==2 ? 3. : kind==5 ? 2. : kind==3 || kind==4 ? 1. : 0.;
		bool turned = kind==4;
		vec4 look = part_look(parts,(turned ? q.yx : q)*(made==1. ? .8 : .62),made)*parts_on;
		if (turned) look.xy = look.yx;
		ALBEDO *= 1.+clamp(look.z,-.45,.35);
		ROUGHNESS = clamp(rough+look.w,.18,1.);
		vec3 rise = normalize((VIEW_MATRIX*(abs(face.y)<.7 ? vec4(0.,1.,0.,0.) : vec4(1.,0.,0.,0.))).xyz);
		// q 의 세로는 위가 양수라 그림의 세로와 반대다.
		NORMAL = normalize(NORMAL+normalize(cross(rise,NORMAL))*look.x-rise*look.y);
	}
	if (abs(bump)>.001 && abs(face.y)<.5) {
		vec3 up = normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
		NORMAL = normalize(NORMAL+up*bump);
	}
	if (abs(lean)>.001 && abs(face.y)<.5) {
		vec3 up = normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
		NORMAL = normalize(NORMAL+normalize(cross(up,NORMAL))*lean);
	}
}
