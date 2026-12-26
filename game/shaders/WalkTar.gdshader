shader_type spatial;
render_mode cull_disabled;
// 큰길 선로 쪽 보도의 묵은 아스팔트(N193·N186·N230·N226)와 울타리 밑의 콘크리트 판. world/roads/WalkTar.gd 가 재질을 만든다.
// UV 는 (따라간 거리, 울타리에서 떨어진 거리)이고 metre 를 곱하면 m 가 된다. band 는 콘크리트 판 띠의 폭이고 0이면 아스팔트만 깐다.
uniform float metre = 1.;
uniform float band = 0.;
#include "res://shaders/WalkTar.gdshaderinc"

void vertex() {
	tar_spot = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec2 at = UV*metre;
	vec2 q = tar_spot.xz;
	float px = max(fwidth(at.x),fwidth(at.y));
	Tar road = tar_at(q,px);
	float broad = road.broad;
	float mid = road.mid;
	float grit = road.grit;
	vec3 col = road.col;
	vec2 push = road.push;
	float rough = road.rough;
	float gloss = .42;
	float edge = band>0. ? smoothstep(band-.004-px,band+.004+px,at.y) : 1.;
	if (edge<1.) {
		// 콘크리트 판. 줄마다 어긋나게 놓이고 색과 기울기가 조금씩 다르다. 귀는 닳아 둥글다.
		vec2 size = vec2(.60,.305);
		vec2 p = at/size;
		p.x += .5*mod(floor(p.y),2.);
		vec2 id = floor(p);
		vec2 f = fract(p)*size;
		vec2 e = min(f,size-f);
		float rim = min(e.x,e.y);
		float seen = 1.-smoothstep(.03,.10,px);
		float seam = (1.-smoothstep(.004,.006+px,rim))*seen;
		float round_off = (1.-smoothstep(.004,.016,rim))*seen;
		float tone = tar_hash(id+40.);
		vec3 slab = vec3(.078,.077,.073)*mix(.84,1.12,tone)*mix(.74,1.24,grit)*mix(.92,1.08,mid);
		// 울타리 밑에 쌓인 흙과 이끼
		float dirt = 1.-smoothstep(.02,.28,at.y+.14*(broad-.5)+.10*(mid-.5));
		slab = mix(slab,mix(vec3(.056,.048,.034),vec3(.038,.046,.021),smoothstep(.45,.7,broad))*(.5+.9*grit),dirt*.8);
		slab *= mix(1.,.80,round_off)*mix(1.,.40,seam);
		vec3 pit = (texture(slab_dents,q*.8+id*.37).xyz*2.-1.)*scanned;
		vec2 slab_push = pit.xy*vec2(1.,-1.)*.6+vec2(grit-.5,mid-.5)*.16+(vec2(tone,tar_hash(id+9.))-.5)*.030;
		// 판의 귀가 기운 쪽. UV 방향을 땅의 방향으로 옮긴다.
		vec2 lean = e.x<e.y ? vec2(sign(f.x-size.x*.5),0.) : vec2(0.,sign(f.y-size.y*.5));
		vec2 gx = dFdx(at);
		vec2 gy = dFdy(at);
		vec2 wx = dFdx(q);
		vec2 wy = dFdy(q);
		float det = gx.x*gy.y-gx.y*gy.x;
		if (abs(det)>1e-12) {
			vec2 du = (wx*gy.y-wy*gx.y)/det;
			vec2 dv = (wy*gx.x-wx*gy.x)/det;
			slab_push += (du*lean.x+dv*lean.y)*round_off*.45;
		}
		col = mix(slab,col,edge);
		push = mix(slab_push,push,edge);
		rough = mix(clamp(.70+.16*grit+.12*dirt+.1*seam,.5,.96),rough,edge);
		gloss = mix(.40*(1.-seam),gloss,edge);
		col *= 1.-.45*(1.-smoothstep(.0,.02+px,abs(at.y-band)))*seen;
	}
	ALBEDO = col;
	vec3 up = tar_tilt(normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz),push,px);
	NORMAL = normalize((VIEW_MATRIX*vec4(up,0.)).xyz);
	ROUGHNESS = rough;
	SPECULAR = gloss;
}
