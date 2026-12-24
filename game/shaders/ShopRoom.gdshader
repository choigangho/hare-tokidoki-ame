shader_type spatial;
// 가게 유리 너머로 보이는 방. 납작한 판 한 장에 눈길을 방 안까지 이어, 걸으면 안쪽이 따로 움직여 보인다.
// ShopKit.gd 의 room()이 놓는다. 판의 가운데가 원점, 오른쪽이 x, 길 쪽이 z(m).
render_mode unshaded, shadows_disabled;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap;
uniform vec2 size = vec2(3.,2.6);
uniform float depth = 3.4;
// 방 안 불의 밝기. 날씨마다 Look.gd 가 바꾼다.
uniform float lamp = .6;
uniform vec3 warm : source_color = vec3(1.,.80,.55);
varying vec3 place;
varying vec3 eye;
const float COUNTER = 1.0;
const float LAMP_Y = 1.86;

float room_hash(vec2 c) {
	return fract(sin(dot(c,vec2(127.1,311.7)))*43758.5453);
}

void vertex() {
	place = VERTEX;
	eye = (inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
}

// 매단 등 셋이 그 자리에 주는 빛. 바닥 높이가 y=0 인 자리로 받는다.
float room_light(vec3 p,vec3 n) {
	float sum = .045;
	for (int i=0;i<3;i++) {
		vec3 d = vec3((float(i)-1.)*size.x*.33,LAMP_Y-.12,-depth*.40)-p;
		float r = dot(d,d)+.10;
		sum += .46*max(0.,dot(n,d)*inversesqrt(r)*.9+.1)/r;
	}
	return sum;
}

float room_box(vec2 q,vec2 lo,vec2 hi) {
	vec2 px = max(fwidth(q),vec2(.002));
	vec2 a = smoothstep(lo-px,lo+px,q)*(1.-smoothstep(hi-px,hi+px,q));
	return a.x*a.y;
}

void fragment() {
	vec3 dir = normalize(place-eye);
	vec3 from = place+vec3(0.,size.y*.5,0.);
	float half_wide = size.x*.5+.25;
	vec3 safe = vec3(abs(dir.x)<.0001 ? .0001 : dir.x,abs(dir.y)<.0001 ? .0001 : dir.y,min(dir.z,-.0001));
	float tx = ((safe.x>0. ? half_wide : -half_wide)-from.x)/safe.x;
	float ty = ((safe.y>0. ? size.y : 0.)-from.y)/safe.y;
	float tz = (-depth-from.z)/safe.z;
	float t = min(tx,min(ty,tz));
	vec3 p = from+safe*t;
	vec3 n = tz<=min(tx,ty) ? vec3(0.,0.,1.) : tx<=ty ? vec3(-sign(safe.x),0.,0.) : vec3(0.,-sign(safe.y),0.);
	vec3 col;
	vec3 shine = vec3(0.);
	if (n.z>.5) {
		// 안벽: 아래는 타일, 위는 그을린 회벽, 병이 늘어선 선반과 차림표
		col = vec3(.40,.31,.20)*(.75+.5*texture(grain,p.xy*.5).r);
		vec2 tile = p.xy/vec2(.10,.10);
		vec2 seam = abs(fract(tile)-.5);
		if (p.y<1.35) col = vec3(.50,.47,.40)*(.86+.2*room_hash(floor(tile)))*(1.-.35*smoothstep(.42,.48,max(seam.x,seam.y)));
		for (int i=0;i<2;i++) {
			float y = 1.42+.34*float(i);
			float spot = floor(p.x/.105);
			float who = room_hash(vec2(spot,y));
			float tall = .15+.11*who;
			float body = room_box(vec2(fract(p.x/.105)-.5,p.y),vec2(-.30,y),vec2(.30,y+tall*.72))+room_box(vec2(fract(p.x/.105)-.5,p.y),vec2(-.12,y),vec2(.12,y+tall));
			vec3 dye = who<.3 ? vec3(.10,.16,.07) : who<.55 ? vec3(.24,.10,.04) : who<.8 ? vec3(.55,.52,.44) : vec3(.36,.07,.05);
			col = mix(col,dye,min(body,1.)*step(.14,fract(who*7.3)));
			col = mix(col,vec3(.17,.10,.055),room_box(p.xy,vec2(-9.,y-.035),vec2(9.,y)));
		}
		// 벽에 붙인 종이 차림표. 머리에 붉은 줄을 둘렀다.
		float note = floor(p.x/.20);
		vec2 slip = vec2(fract(p.x/.20)*.20,p.y+.02*room_hash(vec2(note,3.)));
		float paper = room_box(slip,vec2(.035,2.10),vec2(.165,2.42))*step(.18,room_hash(vec2(note,9.)));
		float ink = room_box(slip,vec2(.075,2.13),vec2(.125,2.35))*step(.45,room_hash(floor(slip/vec2(.014,.020))+note));
		col = mix(col,mix(vec3(.78,.72,.56),vec3(.10,.08,.07),ink*.8),paper);
		col = mix(col,vec3(.55,.08,.05),room_box(slip,vec2(.035,2.38),vec2(.165,2.42))*step(.18,room_hash(vec2(note,9.))));
		// 주방으로 난 창의 흰 형광등 빛
		float hatch = room_box(p.xy,vec2(half_wide*.30,1.02),vec2(half_wide*.86,1.74));
		// 그 안의 후드와 선반, 매단 국자, 김 나는 솥
		float dark = room_box(p.xy,vec2(-9.,1.60),vec2(9.,1.74))*.55+room_box(p.xy,vec2(-9.,1.36),vec2(9.,1.375))*.6;
		float hung = fract(p.x/.085);
		dark += room_box(vec2(hung,p.y),vec2(.44,1.46),vec2(.54,1.60))*.7+room_box(vec2(hung,p.y),vec2(.26,1.42),vec2(.72,1.47))*.7;
		dark += room_box(p.xy,vec2(half_wide*.36,1.02),vec2(half_wide*.52,1.24))*.75+room_box(p.xy,vec2(half_wide*.60,1.02),vec2(half_wide*.70,1.16))*.6;
		float steam = exp(-pow(abs(p.x-half_wide*.44)*7.,2.))*(1.-smoothstep(1.24,1.62,p.y))*.35;
		vec3 steel = vec3(.40,.44,.41)*(.50+.40*texture(grain,p.xy*1.3).r)*(1.-clamp(dark,0.,.85))+vec3(.30,.32,.30)*steam;
		// 창틀
		vec2 rim = abs(p.xy-vec2(half_wide*.58,1.38))-vec2(half_wide*.28,.36);
		float edge = smoothstep(-.035,-.030,max(rim.x,rim.y));
		col = mix(col,vec3(.05),hatch*(1.-edge));
		col = mix(col,vec3(.17,.10,.055),hatch*edge);
		shine += steel*hatch*(1.-edge)*.62;
	} else if (abs(n.x)>.5) {
		col = p.y<1.1 ? vec3(.22,.12,.065) : vec3(.42,.33,.21);
		col *= .75+.5*texture(grain,p.zy*.5).r;
	} else if (n.y>.5) {
		vec2 tile = p.xz/.30;
		vec2 seam = abs(fract(tile)-.5);
		col = vec3(.13,.095,.075)*(.8+.4*room_hash(floor(tile)))*(1.-.4*smoothstep(.46,.49,max(seam.x,seam.y)));
	} else {
		col = vec3(.20,.13,.075)*(.7+.6*texture(grain,p.xz*.6).r);
	}
	// 계산대. 앞판은 널, 위는 손때로 반들한 나무.
	float bar_z = -depth*.50;
	float t_front = (bar_z-from.z)/safe.z;
	float y_front = from.y+safe.y*t_front;
	if (y_front<COUNTER && t_front<t && abs(from.x+safe.x*t_front)<half_wide) {
		t = t_front;
		p = from+safe*t;
		n = vec3(0.,0.,1.);
		col = vec3(.25,.125,.06)*(.7+.6*texture(grain,p.yx*.8).r)*(1.-.45*smoothstep(.45,.49,abs(fract(p.x/.12)-.5)));
	} else if (safe.y<0.) {
		float t_top = (COUNTER-from.y)/safe.y;
		vec3 q = from+safe*t_top;
		if (t_top<t && q.z<bar_z && q.z>bar_z-.55 && t_top>0.) {
			t = t_top;
			p = q;
			n = vec3(0.,1.,0.);
			col = vec3(.36,.20,.10)*(.7+.6*texture(grain,p.xz*.9).r);
		}
	}
	// 계산대 위의 양념 통과 그릇
	float t_pot = (bar_z-.16-from.z)/safe.z;
	vec3 q = from+safe*t_pot;
	if (t_pot<t+.7 && q.y>COUNTER && q.y<COUNTER+.30 && abs(q.x)<half_wide) {
		float slot = floor(q.x/.17);
		float who = room_hash(vec2(slot,21.));
		float pot = room_box(vec2(fract(q.x/.17)-.5,q.y),vec2(-.24,COUNTER),vec2(.24,COUNTER+.07+.13*who))*step(.52,fract(who*5.7));
		if (pot>.5) {
			t = t_pot;
			p = q;
			n = vec3(0.,0.,1.);
			col = who<.5 ? vec3(.44,.09,.05) : who<.75 ? vec3(.62,.58,.48) : vec3(.07,.05,.04);
		}
	}
	// 둥근 걸상
	float t_seat = (bar_z+.42-from.z)/safe.z;
	q = from+safe*t_seat;
	if (t_seat<t && t_seat>0. && abs(q.x)<half_wide) {
		float x = (fract(q.x/.58)-.5)*.58;
		float seat = max(room_box(vec2(x,q.y),vec2(-.155,.62),vec2(.155,.70)),max(room_box(vec2(x,q.y),vec2(-.022,.0),vec2(.022,.62)),room_box(vec2(x,q.y),vec2(-.14,.0),vec2(.14,.025))));
		if (seat>.5) {
			t = t_seat;
			p = q;
			n = normalize(vec3(x*3.,q.y>.60 ? .7 : 0.,1.));
			col = q.y>.60 ? vec3(.40,.055,.04) : vec3(.16,.155,.15);
		}
	}
	col *= room_light(p,n)*warm;
	col += shine;
	// 매단 등갓과 전구. 둘레에 옅은 빛이 번진다.
	float t_lamp = (-depth*.40-from.z)/safe.z;
	q = from+safe*t_lamp;
	for (int i=0;i<3;i++) {
		vec2 d = q.xy-vec2((float(i)-1.)*size.x*.33,LAMP_Y);
		float cone = step(0.,d.y)*step(d.y,.13)*step(abs(d.x),.15-.85*d.y);
		float cord = step(.13,d.y)*step(abs(d.x),.006);
		if (t_lamp<t) {
			col = mix(col,vec3(.10,.035,.02),max(cone,cord));
			float bulb = 1.-smoothstep(.036,.05,length(d-vec2(0.,-.012)));
			col = mix(col,warm*4.2,bulb);
		}
		col += warm*.10*exp(-dot(d,d)*22.)*step(t_lamp,t+.4);
	}
	// 안쪽 공기와 유리에 낀 김이 구석을 조금 흐린다.
	col = mix(col,warm*.10,1.-exp(-t*.05));
	ALBEDO = col*lamp;
}
