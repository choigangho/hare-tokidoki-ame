shader_type spatial;
render_mode unshaded, fog_disabled;

uniform sampler2D harbor : hint_default_white, filter_linear, repeat_disable;
varying vec3 town;
varying flat vec3 plane_normal;
varying flat float bay_width;
void vertex() {
	// 카메라를 돌려도 창 사이 간격이 흔들리지 않도록 원래 벽 방향으로 고정한다.
	plane_normal = mat3(MODEL_MATRIX)*NORMAL;
	bay_width = fract(sin(dot(plane_normal.xz,vec2(32.1,17.2)))*63.);
	town = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

// 수관 경계 안에서도 잎 뭉치마다 밝기가 다르다. 시점 이동과 무관하게 같은 자리에 둔다.
float fleck(vec2 p) {
	vec3 a = fract(p.xyx*vec3(.1031,.103,.0973));
	a += dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}

void fragment() {
	vec3 n = plane_normal;
	float light = .34+.96*max(0.,dot(n,normalize(vec3(.308,.755,.579))));
	if (UV.x>3.5) {
		light = mix(light,.97,.62);
	}
	float d = length(VERTEX);
	vec3 tint = COLOR.rgb*light;
	float along = dot(town.xz,vec2(n.z,-n.x));
	float seed = bay_width;
	vec2 cell = vec2(along/mix(2.44,3.36,seed),UV.y/2.85);
	vec2 px = fwidth(cell);
	if(UV.x>.5 && UV.x<1.5) {
		// 먼 섬의 집은 유리와 처마 밑 그늘만 남긴다.
		vec2 frame = abs(fract(cell)-vec2(.5,.56));
		vec2 opening = 1.-smoothstep(vec2(.27+.094*seed,.227)-.45*px,vec2(.27+.094*seed,.227)+.45*px+.001,frame);
		float window = mix(opening.x*opening.y,.215,smoothstep(.23,.67,max(px.x,px.y)));
		tint *= 1.-.32*exp(-abs(UV.y)*1.75);
		float near = 1.-smoothstep(.23,.67,max(px.x,px.y));
		float strip = 1.-smoothstep(.045,.06+px.y,abs(fract(cell.y)-.13));
		tint *= 1.-.34*strip*near;
		vec2 box = floor(cell);
		float pane = fract(sin(dot(box,vec2(35.8,7.1)))*674.3);
		vec3 glass = mix(vec3(.048,.068,.082),vec3(.202,.253,.262),pane*near);
		tint = mix(tint,glass*light,window*.91*step(0.,UV.y));
	} else if(UV.x>1.5 && UV.x<2.5) {
		// 경사면의 판재 이음매가 멀어지면 평균 밝기로 합쳐진다.
		float seam = abs(fract(along*1.62)-.5);
		float visible = 1.-smoothstep(.14,.49,px.x);
		tint *= 1.-.26*visible*(1.-smoothstep(.05,.19,seam));
	} else if(UV.x>3.5) {
		vec2 leaf = town.xz+town.y*vec2(.47,-.66);
		float near = 1.-smoothstep(610.,1220.,d);
		float dots = fleck(floor(leaf*.47))-.5;
		float crisp = 1.-smoothstep(.4,1.15,length(fwidth(leaf)));
		tint *= 1.+near*(.49*dots+.29*crisp*(fleck(floor(leaf*1.18))-.5));
	} else if(UV.x<.5) {
		// 물가의 건물 그림자와 가로수 밑 접지. 바깥 여백은 흰색이다.
		vec2 extent = vec2(textureSize(harbor,0));
		vec2 map_uv = (town.xz+vec2(512.5,extent.y-703.5))/extent;
		tint *= texture(harbor,map_uv).r;
		tint *= .92+.12*sin(town.x*.054+town.z*.086)+.065*cos(town.z*.184);
	}
	vec3 haze = mix(vec3(.328,.502,.637),vec3(.61,.764,.838),smoothstep(720.,2300.,d));
	float air = 1.-exp(-d*.00099);
	// 플레이 구간의 안개와 원경이 만나는 지붕선에서는 같은 밝기를 쓴다.
	air = mix(1.-exp(-d*.00105),air,smoothstep(250.,530.,d));
	// 해무는 물가에 낮게 남기고 중경 능선에는 숲의 밝고 어두운 면이 읽히도록 한다.
	float middle = smoothstep(230.,590.,d)*(1.-smoothstep(870.,1500.,d));
	air *= 1.-middle*(.17+.18*smoothstep(5.,47.,town.y));
	// 낮은 물안개 위로 드러난 능선과 그 뒤의 산을 가른다.
	float ridge = smoothstep(13.,66.,town.y)*smoothstep(580.,1150.,d);
	air *= 1.-.21*ridge*(1.-smoothstep(1270.,2110.,d));
	haze *= mix(vec3(1.),vec3(.83,.93,.985),ridge);
	// 표고 격자 바깥쪽 절단면은 아래의 수면과 같은 색으로 녹인다.
	vec2 edge = abs(town.xz-vec2(175.,400.))/vec2(2260.,1780.);
	float rim = max(smoothstep(.83,1.,max(edge.x,edge.y)),smoothstep(2040.,2550.,d));
	air = mix(air,1.,rim);
	haze = mix(haze,vec3(.61,.764,.838),rim);
	ALBEDO = mix(tint,haze,air);
}
