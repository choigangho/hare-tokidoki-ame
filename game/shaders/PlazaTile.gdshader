shader_type spatial;
// 은행 앞 쉼터. kind 0 은 담에 붙인 흰 정사각 타일, 1 은 부채꼴로 깐 잔돌 포장, 4 는 대좌의 쪼갠 돌 타일, 5 는 물결을 새긴 화강암이다.
uniform int kind = 0;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float cell = .1;
varying vec3 g;

void vertex() {
	g = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float hash(vec2 c) {
	return fract(sin(dot(c,vec2(127.1,311.7)))*43758.5453);
}

float cloud(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}

float rough_stone(vec2 q) {
	return .30*cloud(q*2.1)+.28*cloud(q*7.3+9.)+.24*cloud(q*23.+3.)+.18*cloud(q*71.+5.);
}

void fragment() {
	float fine = texture(grain,UV*1.3).r;
	float broad = texture(grain,g.xz*.21+g.y*.13).r;
	vec3 col;
	float joint;
	if (kind==0) {
		vec2 q = UV/cell;
		vec2 id = floor(q);
		vec2 near = (.5-abs(fract(q)-.5))*cell;
		vec2 px = max(fwidth(UV),vec2(.0004));
		joint = max(1.-smoothstep(.0035,.006+px.x,near.x),1.-smoothstep(.0035,.006+px.y,near.y));
		joint *= clamp(1.25-max(px.x,px.y)*16.,.16,1.);
		float pick = hash(id);
		col = mix(vec3(.27,.265,.25),vec3(.52,.515,.49),pick*.75+.25*fine);
		// 윗면 가장자리에서 흘러내려 앞면에 얼룩덜룩 밴 검은 때(N293 H135·H180). 윗면은 비교적 하얗다.
		float soot = smoothstep(.42,.70,.6*cloud(vec2(UV.x*3.1,UV2.x*1.6))+.4*cloud(vec2(UV.x*11.,UV2.x*4.)));
		col *= 1.-.52*soot*step(UV2.x,.498);
		col *= 1.+.10*step(.4999,UV2.x);
		// 빗물이 고이는 밑동과 줄눈 둘레의 때. UV2.x 는 바닥에서 잰 높이다.
		float low = 1.-smoothstep(.02,.24,UV2.x);
		col *= mix(1.,.50+.30*broad,low);
		col *= .70+.52*broad;
		col = mix(col,vec3(.062,.058,.050),joint*.92);
		ROUGHNESS = .55+.3*joint;
	} else if (kind==4) {
		// UV2.y 는 옆면에 붙은 타일의 장수(윗면은 0). 맨 윗줄과 양 끝 줄은 매끈하고 나머지는 거칠게 쪼갠 돌이다.
		const float C = .108;
		vec2 q = UV/C;
		vec2 id = floor(q);
		vec2 near = (.5-abs(fract(q)-.5))*C;
		vec2 px = max(fwidth(UV),vec2(.0004));
		joint = max(1.-smoothstep(.0028,.005+px.x,near.x),1.-smoothstep(.0028,.005+px.y,near.y))*clamp(1.25-max(px.x,px.y)*14.,.16,1.);
		bool top = UV2.y<.5;
		float plain = top || id.y<.5 || id.x<.5 || id.x>UV2.y-1.5 ? 1. : 0.;
		float pick = hash(id+floor(UV2.y)*3.);
		float lump = rough_stone(UV*3.1+id*7.);
		vec3 smooth_one = mix(vec3(.175,.174,.170),vec3(.285,.283,.275),pick*.6+.4*fine);
		vec3 split = mix(vec3(.15,.135,.115),vec3(.36,.335,.295),clamp(pick*.55+lump*.75-.12,0.,1.));
		split *= .55+.85*lump;
		// 윗줄 밑으로 번진 검은 때. 쪼갠 면의 오목한 곳에 짙게 남는다.
		float soot = smoothstep(.46,.72,.55*cloud(vec2(UV.x*2.3,UV.y*3.))+.45*cloud(UV*13.));
		split *= 1.-.55*soot;
		col = mix(split,smooth_one,plain);
		col *= (.72+.42*broad)*(top ? 1.-.35*smoothstep(.55,.8,cloud(UV*vec2(5.,3.))) : 1.);
		col *= mix(1.,.62,1.-smoothstep(.0,.16,UV2.x));
		col = mix(col,vec3(.055,.052,.046),joint*.9);
		if (plain<.5) {
			float close = clamp(1.4-max(px.x,px.y)*160.,0.,1.);
			vec2 lean = vec2(rough_stone((UV+vec2(.006,0.))*3.1+id*7.)-lump,rough_stone((UV+vec2(0.,.006))*3.1+id*7.)-lump)/.006*.018;
			NORMAL = normalize(NORMAL-close*(TANGENT*lean.x-BINORMAL*lean.y)*3.2);
		}
		ROUGHNESS = mix(.92,.62,plain);
	} else if (kind==5) {
		// 잔 알갱이가 박힌 회색 화강암. COLOR.r 이 1인 곳은 거칠게 쪼아 새긴 물결이라 희끗하다.
		vec2 q = abs(normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz).y)>.6 ? g.xz : vec2(g.x+g.z,g.y);
		float grit = clamp(1.3-fwidth(q.x+q.y)*160.,0.,1.);
		float fleck = mix(.5,.55*hash(floor(q*260.))+.45*hash(floor(q*130.)+7.),grit);
		vec3 even = vec3(.172,.176,.180)*(.55+.9*fleck)*(.90+.18*fine);
		float comb = cloud(vec2(dot(g.xz,vec2(.83,-.56))*7.+2.*cloud(g.xz*3.),dot(g.xz,vec2(.56,.83))*34.));
		vec3 foam = mix(vec3(.115,.130,.155),vec3(.34,.355,.375),smoothstep(.25,.85,comb*.65+.35*rough_stone(g.xz*2.)));
		col = mix(even,foam*(.80+.3*fine),COLOR.r);
		// 물마루 밑과 물가의 묵은 때
		col *= 1.-.22*smoothstep(.35,.75,cloud(q*.9)*.6+.4*cloud(q*2.3+5.))*(1.-COLOR.r);
		ROUGHNESS = mix(.72,.88,COLOR.r);
	} else {
		// 반지름 60 cm 부채를 반 칸씩 엇갈려 겹친다. 한 화소가 놓일 부채를 앞줄부터 찾는다.
		const float R = .60;
		vec2 q = UV;
		float row = ceil(q.y/(R*.5));
		vec2 rel = vec2(0.);
		float r = 9.;
		float who = 0.;
		for (int i=0;i<3;i++) {
			float k = row-float(i);
			float shift = mod(k,2.)*R;
			float mid = floor((q.x-shift)/(2.*R)+.5)*2.*R+shift;
			vec2 v = q-vec2(mid,(k-1.)*R*.5);
			float d = length(v);
			if (d<=R && v.y>=0.) { rel = v; r = d; who = k*17.+mid; break; }
			if (i==2) { rel = v; r = d; who = k*17.+mid; }
		}
		float ring = r/.086;
		float ri = floor(ring);
		float arc = atan(rel.x,max(rel.y,.0001))*(ri+.5)*.086/.092;
		vec2 id = vec2(ri*7.+who,floor(arc));
		vec2 near = (.5-abs(vec2(fract(ring),fract(arc))-.5))*.088;
		float px = max(fwidth(UV.x),fwidth(UV.y));
		joint = 1.-smoothstep(.004,.008+px,min(near.x,near.y));
		joint *= clamp(1.4-px*13.,.0,1.);
		col = mix(vec3(.125,.137,.150),vec3(.255,.272,.290),hash(id)*.7+.3*fine);
		col *= .74+.5*broad;
		col = mix(col,vec3(.060,.062,.064),joint*.72);
		ROUGHNESS = .84;
	}
	ALBEDO = col;
}
