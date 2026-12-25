shader_type spatial;
// 은행 앞 쉼터. kind 0 은 담에 붙인 흰 정사각 타일, 1 은 부채꼴로 깐 잔돌 포장, 2 는 쪼개 놓은 바위 판이다.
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
	} else if (kind==2) {
		// UV 는 바위의 가로·세로 비율(0~1), COLOR.r 은 큰 굴곡이다.
		float wave = COLOR.r;
		float t = UV.y;
		float edge = t+.16*(wave-.5)+.05*(texture(grain,g.xz*.9).r-.5);
		float warm = 1.-smoothstep(.40,.47,edge);
		vec3 cold = mix(vec3(.13,.142,.155),vec3(.235,.25,.265),fine);
		vec3 sand = mix(vec3(.150,.142,.125),vec3(.255,.243,.215),fine);
		float lump = rough_stone(g.xz);
		col = mix(cold,sand,warm)*(.78+.42*broad)*(.52+.94*lump);
		// 결을 따라 앉은 때와 물이 고였던 검은 자국(N296 H315)
		float stain = smoothstep(.60,.68,rough_stone(g.xz*1.3+4.));
		col = mix(col,vec3(.085,.085,.08),stain*.6);
		vec3 step_x = (VIEW_MATRIX*vec4(1.,0.,0.,0.)).xyz;
		vec3 step_z = (VIEW_MATRIX*vec4(0.,0.,1.,0.)).xyz;
		float near_by = clamp(1.5-max(fwidth(g.x),fwidth(g.z))*40.,0.,1.);
		NORMAL = normalize(NORMAL-near_by*.9*(step_x*(rough_stone(g.xz+vec2(.03,0.))-lump)+step_z*(rough_stone(g.xz+vec2(0.,.03))-lump))/.12);
		// 두 면이 만나는 깨진 턱
		col *= 1.-.45*exp(-pow(abs(edge-.44)/.018,2.));
		float px = max(fwidth(UV.x),fwidth(UV.y));
		float jag = .035*(cloud(g.xz*4.)-.5)+.012*(cloud(g.xz*19.)-.5);
		float a = abs(UV.x-.34-.07*(t-.5)-jag);
		float b = abs(UV.x-.67+.11*(t-.5)+jag);
		float c = UV.x>.36 ? 1. : abs(t-.56-.10*UV.x-jag);
		joint = 1.-smoothstep(.0012,.003+px*.7,min(min(a,b),c));
		col = mix(col,vec3(.04),joint*.8);
		ROUGHNESS = .9;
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
		col = mix(vec3(.215,.225,.235),vec3(.43,.44,.445),hash(id)*.7+.3*fine);
		col *= .74+.5*broad;
		col = mix(col,vec3(.10,.10,.095),joint*.62);
		ROUGHNESS = .84;
	}
	ALBEDO = col;
}
