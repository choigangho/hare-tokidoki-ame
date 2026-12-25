shader_type spatial;

uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 roof;
varying vec3 ridge_axis;
varying vec2 spot;

float speckle(vec2 q) {
	vec2 c = floor(q);
	vec2 f = q-c;
	f = f*f*(3.-2.*f);
	vec4 h = fract(sin(vec4(0.,1.,57.,58.)+dot(c,vec2(1.,57.)))*43758.5453);
	return mix(mix(h.x,h.y,f.x),mix(h.z,h.w,f.x),f.y);
}

float cloud(vec2 q) {
	return .55*speckle(q)+.29*speckle(q*2.13+5.)+.16*speckle(q*4.41+11.);
}

void vertex() {
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 n = mat3(MODEL_MATRIX)*NORMAL;
	vec3 axis = abs(n.y)>.9999 ? vec3(1.,0.,0.) : normalize(vec3(n.z,0.,-n.x));
	spot = p.xz;
	roof = vec2(dot(p,axis),dot(p,cross(n,axis)));
	ridge_axis = mat3(VIEW_MATRIX)*axis;
}

float line(float t,float width,float px) {
	return 1.-smoothstep(width-.5*px,width+.5*px,abs(fract(t+.5)-.5));
}

void fragment() {
	float kind = floor(UV.x+.5);
	vec2 p = roof/vec2(.285,.247);
	vec2 px = max(vec2(.001),fwidth(p));
	vec2 fade = 1.-smoothstep(vec2(.18),vec2(.87),px);
	vec3 grain_color = texture(grain,roof*.32).rgb;
	vec3 base = COLOR.rgb*(.78+.64*grain_color);
	ROUGHNESS = .82;
	if(kind==0.) {
		// 방수 시트의 폭과 겹침 자국. 먼 지붕은 이음매부터 흐려진다.
		vec2 sheet = mat2(vec2(.94,-.341),vec2(.341,.94))*roof;
		float width = max(.001,fwidth(sheet.x));
		float joint = line(sheet.x,.019,width);
		float wear = texture(grain,sheet*vec2(.24,.093)).r-.32;
		float strip = fract(sin(floor(sheet.x)*15.43)*415.17)-.5;
		base *= vec3(.60,.71,.86)*(1.+.68*wear+(.095*strip-.39*joint)*(1.-smoothstep(.16,.64,width)));
	} else if(kind==1.) {
		// 골의 양끝은 높고 가운데는 낮다. 얹힌 기와의 코도 같은 곡선을 따른다.
		float phase = 6.283185*p.x;
		float arch = cos(phase);
		float roll = sin(phase)*(.35+.21*arch);
		float course = p.y-.087*arch;
		vec2 id = floor(vec2(p.x,course));
		float tile = fract(sin(dot(id,vec2(3.73,49.83)))*427.6);
		float glaze = (tile-.5)*fade.x*fade.y;
		float edge_px = px.y+.48*px.x;
		float visible = 1.-smoothstep(.2,.9,edge_px);
		float joint = line(course+.035,.063,edge_px)*visible;
		float lip = line(course-.074,.051,edge_px)*visible;
		vec3 uphill = cross(NORMAL,ridge_axis);
		// 각 줄의 끝이 아래 줄 위로 살짝 들려 볕이 비치는 각도가 바뀐다.
		float pitch = (.074-.5*joint-.24*lip+.12*glaze)*visible;
		NORMAL = normalize(NORMAL+roll*fade.x*ridge_axis+pitch*uphill);
		base *= vec3(1.)+glaze*vec3(.36,.29,.21);
		base *= (1.-.66*joint+.19*lip)*(1.+(.13*arch-.24*line(p.x-.116,.038,px.x))*fade.x);
		ROUGHNESS = .665+.14*glaze+.14*joint-.084*lip;
	} else if(kind==2.) {
		// 금속 지붕의 접어 올린 이음매와 판별로 다른 바램
		float sheet = p.x*.63;
		float pixel = px.x*.63;
		float strength = 1.-smoothstep(.18,.76,pixel);
		// 물길은 판을 따라 길게, 이음매 양쪽에는 좁게 때가 남는다.
		float streak = texture(grain,roof*vec2(1.6,.14)).r-grain_color.r;
		float rib = line(sheet,.033,pixel);
		float shadow = line(sheet-.057,.041,pixel);
		float fold = line(sheet+.065,.013,pixel);
		float edge = 1.-smoothstep(.035,.19,abs(fract(sheet+.5)-.5));
		float weather = fract(sin(floor(sheet)*17.69)*313.71)-.5;
		float bow = sin(6.283185*sheet);
		base *= 1.+.65*streak+(.39*rib-.52*shadow-.15*fold-.21*edge+.26*weather)*strength;
		NORMAL = normalize(NORMAL+ridge_axis*(.52*(rib-shadow)+.052*bow)*strength);
		ROUGHNESS = clamp(.59+.48*streak+(.22*weather+.15*edge-.24*rib)*strength,.32,.9);
	} else if(kind==3.) {
		// 슬레이트의 엇갈린 줄눈과 햇빛을 받는 얇은 끝단
		float col = p.x*.75+.5*mod(floor(p.y),2.);
		float joint = line(col,.022,px.x*.75)*fade.x*fade.y;
		float row = line(p.y+.025,.049,px.y)*fade.y;
		float lip = line(p.y-.046,.026,px.y)*fade.y;
		float tile = fract(sin(dot(floor(vec2(col,p.y)),vec2(7.43,3.17)))*213.4)-.5;
		base *= 1.-.52*row+.19*lip-.32*joint+.22*tile*fade.x*fade.y;
		NORMAL = normalize(NORMAL-.27*lip*cross(NORMAL,ridge_axis));
	}
	// 상점가 둘레의 지붕만 때가 타고 덧댄 자국이 있다(항공사진). 언덕과 바닷가 집은 그대로다.
	vec2 off = max(abs(spot-vec2(312.,-82.))-vec2(80.,48.),0.);
	float old = 1.-smoothstep(0.,10.,length(off));
	if(old>0.) {
		float house = cloud(spot*.035);
		float blot = smoothstep(.46,.72,cloud(roof*vec2(.42,.30)+house*9.));
		float run = smoothstep(.50,.80,cloud(roof*vec2(2.3,.26)+4.));
		float moss = smoothstep(.56,.74,cloud(roof*vec2(.9,.7)+17.));
		vec3 worn = mix(base,base*vec3(.46,.43,.39),blot*.75);
		worn = mix(worn,worn*vec3(.55,.50,.44),run*.55);
		if(kind==1. || kind==3.) worn = mix(worn,vec3(.085,.088,.058),moss*.40);
		if(kind==2.) worn = mix(worn,vec3(.165,.078,.042),smoothstep(.55,.72,cloud(roof*vec2(1.5,.55)+31.))*.55);
		// 갈아 끼운 판. 칸마다 있거나 없다.
		vec2 cell = roof/vec2(1.9,1.24);
		float pick = fract(sin(dot(floor(cell),vec2(12.9898,78.233)))*43758.5453);
		vec2 rim = abs(fract(cell)-.5);
		float sheet = step(.945,pick)*step(rim.x,.46)*step(rim.y,.44)*(1.-smoothstep(.3,.9,max(fwidth(cell.x),fwidth(cell.y))));
		worn = mix(worn,mix(base*1.22+.012,vec3(.115,.072,.050),step(.975,pick))*(.8+.55*grain_color),sheet*.8);
		base = mix(base,worn,old);
		ROUGHNESS = mix(ROUGHNESS,max(ROUGHNESS,.82),old*max(blot,moss));
	}
	ALBEDO = base;
}
