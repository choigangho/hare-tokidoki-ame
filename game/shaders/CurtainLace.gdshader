shader_type spatial;
render_mode cull_disabled, specular_disabled, depth_draw_never;
// 창 쪽에 치는 얇은 속커튼. 접힌 옆면은 실이 겹쳐 짙고 펴진 곳은 방이 비친다.
global uniform float wx_day;
#include "res://shaders/PaneLife.gdshaderinc"
#include "res://shaders/Drapery.gdshaderinc"
#include "res://shaders/CurtainHang.gdshaderinc"

void vertex() {
	HANG_VERTEX(.040)
}

void fragment() {
	vec2 spot = hang_glass();
	vec2 inset = hang_code.yz*.5-abs(spot);
	if (min(inset.x,inset.y)<0.) discard;
	float seed = hang_seed();
	vec3 ray = mat3(INV_VIEW_MATRIX)*VIEW;
	vec3 local = normalize(hang_norm);
	vec3 norm = hang_side*local.x+vec3(0.,local.y,0.)+hang_out*local.z;
	norm *= dot(norm,ray)<0. ? -1. : 1.;
	NORMAL = normalize(mat3(VIEW_MATRIX)*norm);
	float pixel = max(length(dFdx(UV)),length(dFdy(UV)));
	float edge_on = 1.-abs(dot(norm,ray));
	float hem = 1.3-UV.y;
	float soft = max(pixel,.0015);
	// 밑단 위의 꽃 레이스와 물결 끝단
	vec2 p = vec2(abs(fract(UV.x/.09)-.5)*.09,hem-.115);
	float r = length(p);
	float a = atan(p.y,p.x);
	float motif = 1.-smoothstep(-soft,soft,abs(r-.027*(.8+.2*cos(a*6.)))-.0045);
	motif = max(motif,1.-smoothstep(-soft,soft,r-.008));
	motif = max(motif,1.-smoothstep(-soft,soft,abs(hem-.050-.012*cos(UV.x*69.8))-.004));
	motif = max(motif,1.-smoothstep(-soft,soft,abs(hem-.182)-.003))*step(.30,COLOR.a);
	float net = drape_noise(UV*430.)*(1.-smoothstep(.001,.004,pixel));
	float cover = .20+.42*edge_on*edge_on+.08*net+.30*motif*(1.-smoothstep(.012,.03,pixel))+.20*(1.-smoothstep(.018,.024,hem));
	float frame = .5+.5*smoothstep(0.,.10,min(inset.x,inset.y));
	ALBEDO = COLOR.rgb*mix(1.,UV2.x,.4)*frame;
	AO = UV2.x*frame;
	LIGHT_VERTEX = VERTEX+VIEW*length(hang_eye-hang_at)*(.02-hang_at.z)/max(hang_eye.z-hang_at.z,.001);
	EMISSION = hang_lamp(seed,CAMERA_VISIBLE_LAYERS)*COLOR.rgb*.55*UV2.x*frame;
	ROUGHNESS = .95;
	ALPHA = min(cover,.88);
}
