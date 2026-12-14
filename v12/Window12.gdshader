shader_type spatial;
render_mode specular_schlick_ggx;

// 창틀 안쪽 9 cm에 천이 있다고 보고 시선 방향으로 투영한다.
// 정점색은 창마다 같은 난수와 폭, 높이를 담고 있다.
void fragment() {
	float seed = COLOR.r;
	// 창밖의 발은 가까이서만 엮은 끈과 대나무 살을 구분한다.
	if (UV.x>1.5) {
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
		float facing = max(0.12,dot(VIEW,NORMAL));
		vec3 right = cross(vec3(0.0,1.0,0.0),norm);
		vec2 uv = UV - 0.09*vec2(dot(eye,right),eye.y)/(size_m*facing);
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
				float band = 0.81+0.19*detail*sin(slat*6.28318);
				vec3 blind = mix(vec3(0.40,0.37,0.30),vec3(0.19,0.26,0.26),variant);
				inside = mix(inside,blind*band,smoothstep(edge-0.006,edge+0.006,uv.y));
			} else if (seed<0.87) {
				// 양쪽 주름과 묶인 부분의 곡률
				float tuck = exp(-10.0*(uv.y-0.37)*(uv.y-0.37));
				float gap = open*open*(0.20+0.19*tuck)-0.014;
				float x = uv.x-0.5+(variant-0.5)*0.12;
				float phase = (abs(x)-gap)*size_m.x*40.0;
				float folds = 0.78+detail*(0.16*sin(phase)+0.055*sin(phase*2.13));
				vec3 linen = mix(vec3(0.46,0.405,0.32),vec3(0.23,0.33,0.35),variant);
				if (variant<0.15) { linen = vec3(0.31,0.18,0.15); }
				float cloth = smoothstep(gap-0.009,gap+0.009,abs(x));
				inside = mix(inside,linen*folds,cloth);
			}
		}
		// 비스듬히 볼 때 보이는 옅은 하늘빛. 실내는 불투명하게 유지한다.
		float sky = smoothstep(-0.24,0.5,reflect(-eye,norm).y);
		float rim = pow(1.0-facing,3.0);
		ALBEDO = inside*frame*shade;
		EMISSION = mix(vec3(0.011,0.016,0.022),vec3(0.065,0.102,0.137),sky)*(0.48+rim);
		ROUGHNESS = 0.39;
		SPECULAR = 0.27;
	}
}
