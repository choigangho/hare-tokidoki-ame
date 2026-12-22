shader_type spatial;
// 얼굴에 붙은 볼록한 막 위에 눈을 그린다. 눈꺼풀 선 바깥은 비워 얼굴 털이 보인다.
#include "CatLids.gdshaderinc"
uniform vec3 iris : source_color = vec3(.62,.50,.20);
uniform vec3 inner : source_color = vec3(.36,.44,.18);
uniform vec3 liner : source_color = vec3(.11,.070,.050);
uniform float pupil : hint_range(0.,1.) = .80;   // 어둡거나 놀라면 넓어진다
uniform vec2 look = vec2(0.);                    // 눈동자가 쏠린 쪽(고양이의 오른쪽, 위쪽)
varying float side;

float fleck(float x) {
	return fract(sin(floor(x)*91.7)*437.5);
}

void vertex() {
	side = UV2.x;
}

void fragment() {
	vec2 p = UV;
	float px = length(fwidth(p));
	vec2 lid = lids(clamp(p.x,-1.,1.),blink);
	// 눈꺼풀 테: 위는 두껍고 눈꼬리에서 살짝 치켜 올라간다
	float over = p.y-lid.x;
	float under = lid.y-p.y;
	float brim = mix(.118,.095,blink)*(.75+.35*smoothstep(-.6,1.,p.x));
	float sill = .058;
	float past = max(0.,abs(p.x)-1.);
	float out_d = max(over/brim,under/sill);
	// 눈 앞머리의 눈물샘과 눈꼬리 끝
	float tip = length((p-vec2(-.94,-.03))*vec2(.62,1.4))/.055;
	float flick = length((p-vec2(.94,.04))*vec2(.62,1.4))/.055;
	float edge = past>0. ? min(tip,flick) : min(out_d,min(tip,flick));
	if (edge>1.) {
		discard;
	}
	float lit = smoothstep(px,-px,max(over,under))*step(past,0.)*(1.-smoothstep(.92,.98,blink));
	// 홍채
	vec2 q = p-vec2(-.02+look.x*side,.03+look.y);
	q.y /= max(.8,eye_open*.96);
	float r = length(q)/.93;
	float a = atan(q.y,q.x);
	float ray = mix(fleck(a*19.+60.),fleck(a*19.+61.),smoothstep(0.,1.,fract(a*19.)));
	ray = .6*ray+.4*(.5+.5*sin(a*57.+sin(a*13.)*3.));
	float fray = r+(ray-.5)*.10;
	vec3 tint = mix(inner,iris,smoothstep(.42,.74,fray));
	tint *= .72+.42*ray*smoothstep(.95,.45,r);
	// 빛은 위에서 들어와 아래쪽에 고이고 가장자리는 짙다
	tint *= .62+.52*smoothstep(.35,-.80,q.y);
	tint *= 1.-.80*smoothstep(.76,1.0,r);
	// 고양이답게 위아래로 긴 동공. 둘레에 밝은 테가 돈다
	vec2 hole = vec2(mix(.10,.68,pupil),mix(.70,.74,pupil));
	float slit = length(vec2(pow(abs(q.x)/hole.x,1.12),pow(abs(q.y)/hole.y,1.35)));
	tint += iris*.30*smoothstep(1.45,1.08,slit)*smoothstep(.98,1.08,slit);
	tint = mix(vec3(.007,.006,.009),tint,smoothstep(.94,1.05,slit));
	// 윗눈꺼풀이 드리운 그늘과 아래 젖은 선
	tint *= 1.-.72*smoothstep(.34,.0,lid.x-p.y);
	float wet = smoothstep(.10,.045,p.y-lid.y)*smoothstep(-.9,-.2,p.x)*smoothstep(1.,.5,p.x);
	tint = mix(tint,vec3(.52,.40,.36),wet*.55);
	// 창처럼 네모진 큰 빛, 맞은편 작은 빛, 아래에 번진 하늘
	vec2 g = vec2(p.x*side,p.y);
	vec2 box = abs((g-vec2(-.27,.34))*mat2(vec2(.97,.22),vec2(-.22,.97)))-vec2(.045,.075);
	float spark = smoothstep(.125,.085,length(max(box,0.)));
	spark = max(spark,.60*smoothstep(.075,.040,length(g-vec2(.27,-.30))));
	float haze = .16*smoothstep(.40,.05,length((g-vec2(.10,-.48))*vec2(.8,1.5)));
	vec3 rim_tint = mix(liner,vec3(.36,.20,.18),smoothstep(1.,.2,tip)*(1.-blink));
	ALBEDO = mix(rim_tint,tint,lit);
	EMISSION = lit*(tint*.10+vec3(.90,.95,1.)*(spark*.80+haze*.30));
	ROUGHNESS = mix(.75,.07,lit);
	SPECULAR = mix(.2,.45,lit);
}
