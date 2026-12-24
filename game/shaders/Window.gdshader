shader_type spatial;
render_mode specular_schlick_ggx;

uniform sampler2D skyline : filter_linear, repeat_disable;
uniform float rows = 0.;
// 저녁에 켜는 방 안의 불(world/Air.gd)
uniform float lamp = 0.;
// 한낮 1, 한밤 0. 유리에 비친 하늘은 낮에만 밝다.
global uniform float wx_day;
varying flat float horizon_row;

void vertex() {
	horizon_row = -1.;
	if (UV.x>7.5) {
		vec2 cell = floor((UV-vec2(8.,0.)+.25)*.5);
		horizon_row = cell.x+64.*cell.y;
		UV -= vec2(8.,0.)+2.*cell;
	}
}

// 얇은 속커튼은 바깥 천보다 더 깊은 곳에 두고 유리창은 불투명하게 유지한다.
vec3 drapes(vec2 uv, vec2 inner, vec2 size_m, float seed, float detail) {
	float dye = fract(seed*31.73);
	float pull = fract(seed*59.17);
	float tie = fract(seed*13.61);
	float center = .5+(dye-.5)*.13;
	float y = uv.y-(.28+.23*tie);
	float tuck = exp(-25.*y*y);
	float half_gap = .018+pull*.24;
	float left = half_gap*(.72+.7*tie);
	float right = half_gap*(1.42-.72*tie);
	if (seed<.39) {
		// 한쪽으로 걷은 창
		left = tie<.5 ? .52 : pull*.11-.18;
		right = tie<.5 ? pull*.11-.18 : .52;
	} else if (seed<.56) {
		left = -.01;
		right = -.01;
	} else if (seed<.76) {
		left *= .61+.81*tuck;
		right *= .53+.92*tuck;
	}
	float x = uv.x-center;
	float edge = max(-x-left,x-right)*size_m.x;
	// 묶은 쪽만 주름을 당기고 바깥 끝은 창틀 가까이에 그대로 둔다.
	float pattern = edge*min(1.75,.5/max(.5-(x<0. ? left : right),.12));
	float folds = pattern*(34.+17.*tie)+.24*sin(uv.y*4.+dye*6.);
	float wave = .79+detail*(.14*cos(folds)+.056*sin(folds*1.94+.8));
	float hem = min(abs(edge-.023),abs(uv.y*size_m.y-.058));
	wave *= 1.-.16*detail*(1.-smoothstep(.003,.009,hem));
	vec3 linen = mix(vec3(.42,.382,.319),vec3(.198,.285,.30),dye);
	if (dye<.12) { linen = vec3(.295,.17,.145); }
	if (dye>.83) { linen = vec3(.30,.33,.216); }
	if (seed>=.56 && seed<.76) {
		float ribbon = 1.-smoothstep(.018,.029,abs(y+.046*x)*size_m.y);
		wave *= 1.-.39*ribbon*detail;
	}
	vec3 behind = vec3(.031,.042,.048);
	if (tie>.24) {
		float pleat = .76+.13*detail*sin(inner.x*size_m.x*74.);
		float border = smoothstep(.005,.036,abs(inner.x-.5));
		behind += vec3(.16,.173,.167)*pleat*border;
	}
	return mix(behind,linen*wave,smoothstep(-.005,.005,edge));
}

void fragment() {
	float seed = COLOR.r;
	// 창밖의 발은 가까이서만 엮은 끈과 대나무 살을 구분한다.
	if (UV.x>3.5) {
		// 젖빛 유리와 세로 골 유리. 멀어지면 가는 골만 사라진다.
		float x = (UV.x-4.)*COLOR.g*6.;
		float grain = cos(x*297.)*(1.-smoothstep(.003,.013,fwidth(x)));
		float edge = min(min(UV.x-4.,5.-UV.x),min(UV.y,1.-UV.y));
		vec3 frost = mix(vec3(.25,.32,.325),vec3(.50,.49,.435),seed);
		ALBEDO = frost*(.78+.16*UV.y+.085*grain)*(.68+.32*smoothstep(.0,.11,edge));
		EMISSION = vec3(.018,.026,.031)*wx_day;
		ROUGHNESS = .56;
		SPECULAR = .23;
	} else if (UV.x>1.5) {
		vec2 p = (UV-vec2(2.5,0.0))*COLOR.gb*vec2(6.0,4.0);
		vec2 pixel = fwidth(p);
		float row = p.y*77.0;
		float slat = 0.13*sin(row*6.28318)+0.09*sin(floor(row)*43.74);
		float cord = abs(fract(p.x/.145+0.5)-0.5)*.145;
		float string_mask = 1.0-smoothstep(.002,.004+pixel.x*.5,cord);
		vec3 reed = mix(vec3(.47,.29,.13),vec3(.31,.215,.12),seed);
		reed *= 1.0+slat*(1.0-smoothstep(.002,.0065,pixel.y));
		reed *= 1.0-.76*string_mask*(1.0-smoothstep(.006,.028,pixel.x));
		ALBEDO = reed*(1.0-.33*smoothstep(.75,1.0,UV.y));
		ROUGHNESS = .85;
		SPECULAR = .12;
	} else {
		vec2 size_m = max(COLOR.gb * vec2(6.0,4.0),vec2(0.1));
		vec3 eye = mat3(INV_VIEW_MATRIX)*VIEW;
		vec3 norm = mat3(INV_VIEW_MATRIX)*NORMAL;
		float facing = clamp(dot(VIEW,NORMAL),.12,1.);
		vec3 right = cross(vec3(0.0,1.0,0.0),norm);
		vec2 ray = vec2(dot(eye,right),eye.y)/(size_m*facing);
		vec2 uv = UV - .085*ray;
		vec2 border = min(UV,1.0-UV)*size_m;
		float frame = 0.53+0.47*smoothstep(0.0,0.09,min(border.x,border.y));
		float shade = 1.0-0.38*smoothstep(0.65,1.0,UV.y);
		float dist = length(VERTEX);
		float detail = 1.0-smoothstep(8.0,26.0,dist);
		vec3 inside = vec3(0.035,0.043,0.052);
		float variant = fract(seed*31.73);
		float open = fract(seed*59.17);
		if (size_m.y>0.32 && size_m.x>0.42) {
			if (seed<0.24) {
				// 내린 길이가 다른 가로 블라인드
				float edge = 0.02+0.61*open;
				float slat = (uv.y-edge)*size_m.y*19.0;
				float band = .81+.19*detail*sin(slat*6.28318);
				if (variant>.64) { band = .93-.21*detail*(1.-smoothstep(.008,.021,abs(slat-.38)*.052)); }
				vec3 blind = mix(vec3(0.40,0.37,0.30),vec3(0.19,0.26,0.26),variant);
				inside = mix(inside,blind*band,smoothstep(edge-0.006,edge+0.006,uv.y));
			} else if (seed<0.87) {
				inside = drapes(uv,UV-.163*ray,size_m,seed,detail);
			}
		}
		vec3 reflected = reflect(-eye,norm);
		float sky = smoothstep(-.24,.5,reflected.y);
		if (horizon_row>=0. && horizon_row<rows) {
			float azimuth = .5+atan(dot(reflected,right),facing)/PI;
			float height = texture(skyline,vec2(azimuth,(horizon_row+.5)/rows)).r;
			float angle = .5+asin(clamp(reflected.y,-1.,1.))/PI;
			float blur = mix(.038,.009,detail);
			sky = smoothstep(height-blur,height+blur,angle);
		}
		float rim = pow(1.0-facing,3.0);
		ALBEDO = inside*frame*shade;
		EMISSION = mix(vec3(.009,.015,.019),vec3(.091,.136,.18),sky)*(.53+rim)*frame*wx_day;
		// 셋에 하나쯤 불이 켜진다. 커튼에 막힌 만큼 어둡고 등 가까이가 밝다.
		if (lamp>0. && size_m.x>.42 && fract(seed*97.31)<.36) {
			// 안이 밝으면 유리에 비친 하늘은 묻힌다.
			// 등은 창 위쪽 어딘가에 있고, 거기서 멀어질수록 어둡다.
			vec2 bulb = (uv-vec2(.3+.4*variant,.16))*size_m*vec2(.9,1.15);
			float high = .20+1.05*exp(-dot(bulb,bulb)*1.9);
			// 바닥에 비치는 불빛은 WetGlow 가 따로 그린다. 반사 상자에는 옅게만 남긴다.
			if ((CAMERA_VISIBLE_LAYERS&131072u)==0u) high *= .12;
			vec3 warm = mix(vec3(1.,.47,.15),vec3(1.,.60,.27),open);
			ALBEDO *= .35;
			EMISSION = EMISSION*.35+lamp*warm*(.10+2.5*dot(inside,vec3(.33)))*high*frame*shade;
		}
		ROUGHNESS = 0.39;
		SPECULAR = 0.27;
	}
}
