shader_type spatial;
render_mode cull_disabled;
// 큰길에서 참배길 건널목으로 오르는 바닥(N186). world/districts/east/RailWalk.gd 의 ramps()가 쓴다.
// 연석 쪽은 보도의 아스팔트가 그대로 지나가고 그 안쪽만 오래된 콘크리트다. UV 는 (따라간 거리, 선로 쪽 거리) m.
uniform vec4 reach;
#include "res://shaders/WalkTar.gdshaderinc"

void vertex() {
	tar_spot = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec2 at = UV;
	vec2 q = tar_spot.xz;
	float px = max(fwidth(at.x),fwidth(at.y));
	Tar road = tar_at(q,px);
	vec3 slab = vec3(.060,.060,.058)*mix(.78,1.26,road.grit)*mix(.92,1.08,road.mid);
	// 물이 고였다 마른 얼룩과 바퀴가 닿는 두 줄
	float dry = smoothstep(.34,.60,road.broad+.12*(road.grit-.5));
	slab *= mix(.80,1.06,dry);
	float tread = smoothstep(.45,.1,abs(at.x-16.8))+smoothstep(.45,.1,abs(at.x-18.2));
	slab *= 1.-.12*tread;
	// 양옆과 울타리 밑에 쌓인 흙
	float rim = min(at.x-reach.x,reach.y-at.x)+.2*(road.mid-.5);
	float dirt = .65*(1.-smoothstep(.0,.5,rim))*smoothstep(7.1,7.9,at.y);
	slab = mix(slab,vec3(.050,.046,.037)*(.7+.6*road.grit),dirt);
	float edge = 1.-smoothstep(-.01-px,.01+px,at.y-6.98-.02*(road.mid-.5));
	// 이어 친 줄
	float seam = 1.-smoothstep(.006,.012+px,abs(at.y-7.9+.03*(road.mid-.5)));
	slab *= 1.-.5*seam;
	vec2 pit = (texture(slab_dents,q*.6).xy*2.-1.)*scanned*vec2(.8,-.8)+vec2(road.grit-.5,road.mid-.5)*.12;
	ALBEDO = mix(slab,road.col,edge)*(1.-.4*(1.-smoothstep(.0,.025+px,abs(at.y-6.98))));
	vec3 up = tar_tilt(normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz),mix(pit,road.push,edge),px);
	NORMAL = normalize((VIEW_MATRIX*vec4(up,0.)).xyz);
	ROUGHNESS = mix(clamp(.80-.14*tread-.08*dry+.10*road.grit+.10*dirt,.5,.96),road.rough,edge);
	SPECULAR = .42;
}
