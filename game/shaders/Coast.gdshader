shader_type spatial;
// 햇빛과 하늘빛은 그때그때의 날씨에서 받고, 먼 안개는 하늘 끝의 빛깔을 비춰 얻는다.
global uniform vec4 wx_wet;

uniform sampler2D harbor : hint_default_white, filter_linear, repeat_disable;
uniform sampler2D west : hint_default_black, filter_linear, repeat_disable;
varying vec3 town;
varying flat vec3 plane_normal;
varying flat float bay_width;
// 숲은 결이 고르지 않아 빛이 사방으로 퍼진다.
varying float leafy;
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

// 원경의 건물 윤곽에 맞춘 창. 폭이 1픽셀보다 작은 창살과 줄눈은 먼저 흐려진다.
float panel(vec2 delta, vec2 radius, vec2 aa) {
	vec2 edge = smoothstep(radius-aa,radius+aa,abs(delta));
	return (1.-edge.x)*(1.-edge.y);
}

vec3 street_wall(vec3 wall, float seed, vec2 tile, vec2 aa, float floors, float light) {
	float detail = 1.-smoothstep(.026,.14,max(aa.x,aa.y));
	float visible = 1.-smoothstep(.14,.48,max(aa.x,aa.y));
	float above = floors-tile.y;
	vec2 cell = floor(tile);
	vec2 at = fract(tile)-vec2(.5,.535);
	float pick = fleck(cell+vec2(seed*17.,seed*41.));
	float low = step(.65,seed);
	float siding = 1.-smoothstep(.012,.085,aa.y);
	float joint = 1.-smoothstep(.014,.039+aa.y*4.,abs(fract(tile.y*9.)-.5));
	wall *= 1.-joint*siding*(.13+.14*low);
	wall *= 1.-.47*exp(-max(0.,tile.y)*5.);
	float strip = 1.-smoothstep(.021,.032+aa.y,abs(at.y+.44));
	wall *= 1.-.22*strip*visible;
	vec2 size = vec2(.244+.098*seed,.237-.073*low);
	// 일부 1층에는 긴 미닫이창, 작은 방에는 불투명한 유리.
	float tall = step(above,1.)*step(.48,pick);
	size.y += tall*.082;
	at.y -= tall*.053;
	float pane = panel(at,size,aa);
	float sash = panel(at,size+vec2(.023,.02),aa);
	float mullion = panel(at,vec2(.012,size.y),aa);
	float rail = panel(at-vec2(0.,.046),vec2(size.x,.009),aa);
	vec3 glass = mix(vec3(.045,.077,.098),vec3(.253,.325,.34),pick);
	glass *= 1.13-.62*at.y;
	float curtain = step(.46,pick)*smoothstep(.06,.09+aa.x,abs(at.x)-.046*seed);
	glass = mix(glass,vec3(.48,.454,.376),curtain*.56*detail);
	vec3 wood = mix(vec3(.098,.08,.065),vec3(.23,.246,.235),step(.47,seed));
	vec3 face = mix(wall,wood*light,sash);
	face = mix(face,glass*(.29+.71*light),pane*(1.-max(rail,mullion)*detail));
	float cap = panel(at+vec2(0.,size.y+.035),vec2(size.x+.057,.018),aa);
	float sill = panel(at-vec2(0.,size.y+.026),vec2(size.x+.032,.013),aa);
	face *= 1.-.36*detail*panel(at+vec2(.012,size.y-.018),vec2(size.x+.042,.041),aa);
	face = mix(face,vec3(.17,.18,.177)*light,max(cap,sill)*detail);
	face = mix(wall*.87,face,visible);
	float base = smoothstep(-.04,.053,above);
	return mix(vec3(.205,.192,.172)*light,face,base)*(.71+.29*smoothstep(-.16,.47,above));
}

void fragment() {
	vec3 n = plane_normal;
	// 밝기는 light() 가 매긴다. 아래의 창과 벽 무늬는 고른 빛을 받은 색으로 셈한다.
	const float light = 1.;
	leafy = step(3.5,UV.x)*.62;
	float d = length(VERTEX);
	vec3 tint = COLOR.rgb*light;
	float along = dot(town.xz,vec2(n.z,-n.x));
	float seed = bay_width;
	vec2 cell = vec2(along/mix(2.44,3.36,seed),UV.y/2.85);
	vec2 px = fwidth(cell);
	float levels = floor(UV.y/32.);
	vec2 bay = vec2(-UV.x-1.,(UV.y-levels*32.)/2.85);
	vec2 aa = max(.5*fwidth(bay),vec2(.0002));
	if(UV.x<-.5) {
		tint = street_wall(tint,seed,bay,aa,levels,light);
	} else if(UV.x>.5 && UV.x<1.5) {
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
	} else if(UV.x>2.16 && UV.x<2.34) {
		// 박공과 우진각 모두 각 면의 처마에 평행하게 기와를 올린다.
		vec2 tile = vec2(along,-UV.y)/max(.04,length(n.xz))/vec2(.29,.245);
		vec2 fade = 1.-smoothstep(vec2(.23),vec2(.78),fwidth(tile));
		float arc = cos(6.283185*tile.x);
		float course = fract(tile.y);
		tint *= 1.+fade.x*(.16*arc+.07*arc*arc-.035);
		tint *= 1.+fade.y*(.05-.26*(1.-smoothstep(.02,.32,course)));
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
		if (town.x < -40. && town.z < 0.) {
			vec2 uv = 1.+town.xz/vec2(512.,384.);
			float paving = texture(west,uv).r;
			vec3 concrete = mix(vec3(.23,.201,.154),vec3(.251,.254,.243),smoothstep(.52,.92,paving));
			tint = mix(tint,concrete*light,smoothstep(.03,.73,paving));
		}
		tint *= texture(harbor,map_uv).r;
		tint *= .92+.12*sin(town.x*.054+town.z*.086)+.065*cos(town.z*.184);
	}
	// 산 너머로 떨어지는 넓은 구름 그늘. 수평선의 해무는 그대로 남긴다.
	vec2 field = town.xz*vec2(.0047,.0061)+vec2(.3,.6);
	vec2 origin = floor(field);
	vec2 f = smoothstep(vec2(0.),vec2(1.),fract(field));
	float sun = mix(mix(fleck(origin),fleck(origin+vec2(1,0)),f.x),
		mix(fleck(origin+vec2(0,1)),fleck(origin+1.),f.x),f.y);
	float far_shade = smoothstep(265.,550.,d)*(1.-smoothstep(.28,.72,sun))*(1.-smoothstep(0.,.6,wx_wet.x));
	tint *= mix(vec3(1.),vec3(.61,.74,.84),far_shade);
	float air = 1.-exp(-d*.00099);
	// 플레이 구간의 안개와 원경이 만나는 지붕선에서는 같은 밝기를 쓴다.
	air = mix(1.-exp(-d*.00105),air,smoothstep(250.,530.,d));
	// 해무는 물가에 낮게 남기고 중경 능선에는 숲의 밝고 어두운 면이 읽히도록 한다.
	float middle = smoothstep(230.,590.,d)*(1.-smoothstep(870.,1500.,d));
	air *= 1.-middle*(.17+.18*smoothstep(5.,47.,town.y));
	// 낮은 물안개 위로 드러난 능선과 그 뒤의 산을 가른다.
	float ridge = smoothstep(12.,62.,town.y)*smoothstep(480.,990.,d);
	air *= 1.-.33*ridge*(1.-smoothstep(1410.,2130.,d));
	// 표고 격자 바깥쪽 절단면은 아래의 수면과 같은 색으로 녹인다.
	vec2 edge = abs(town.xz-vec2(175.,400.))/vec2(2260.,1780.);
	float rim = max(smoothstep(.83,1.,max(edge.x,edge.y)),smoothstep(2040.,2550.,d));
	air = mix(air,1.,rim);
	// 젖은 벽과 흙은 어두워진다.
	vec3 skin = tint*.44*(1.-.24*wx_wet.x)*(1.-air);
	// 능선의 안개에는 푸른빛이 남는다.
	vec3 veil = air*mix(vec3(1.),vec3(.93,.98,1.),ridge*(1.-rim)*(1.-wx_wet.z));
	ALBEDO = skin+veil;
	METALLIC = air/(air+dot(skin,vec3(.3333))+.0001);
	SPECULAR = 0.;
	ROUGHNESS = .3;
	// 비침용으로 돌린 면이라 Finish.gd 의 지붕 밑 그늘을 받지 않게 한다.
	AO = 1.;
	// 시선 옆쪽 하늘 끝이 비치도록 면을 돌린다. 원래 면의 밝고 어두움은 plane_normal 로 셈한다.
	vec3 eye = normalize(CAMERA_POSITION_WORLD-town);
	vec3 beside = normalize(vec3(-eye.z,.30,eye.x));
	NORMAL = normalize((VIEW_MATRIX*vec4(normalize(eye+beside),0.)).xyz);
}

void light() {
	float lit = max(dot(normalize((VIEW_MATRIX*vec4(plane_normal,0.)).xyz),LIGHT),0.);
	DIFFUSE_LIGHT += mix(lit,.70,leafy)*mix(1.,ATTENUATION,.8)*LIGHT_COLOR/PI;
}
