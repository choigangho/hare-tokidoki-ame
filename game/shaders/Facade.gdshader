shader_type spatial;

uniform sampler2D plaster : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shade_map : hint_default_white, filter_linear, repeat_disable;
// 재료의 요철과 거칠기(PartLook.gdshaderinc). Finish.gd 가 넣고 parts_on 을 켠다.
uniform sampler2DArray parts : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float parts_on = 0.;
varying vec2 wall;
varying vec3 across;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	vec3 n = mat3(MODEL_MATRIX)*NORMAL;
	wall = vec2(dot(p.xz,vec2(n.z,-n.x)),p.y);
	across = mat3(VIEW_MATRIX)*vec3(n.z,0.,-n.x);
}

#include "res://shaders/PartLook.gdshaderinc"

// 화면에서 한 픽셀보다 가늘어지면 줄눈을 부드럽게 지운다.
float seam(float t, float width, float pixel) {
	float d = abs(fract(t+0.5)-0.5);
	return (1.0-smoothstep(width-pixel*0.45,width+pixel*0.45,d))*(1.0-smoothstep(0.12,0.52,pixel));
}

void fragment() {
	vec2 px = max(fwidth(wall),vec2(0.0001));
	float style = floor(UV.x+0.00015);
	vec3 coat = texture(plaster,wall/2.8).rgb;
	float light = 1.-smoothstep(16.,53.,length(VERTEX));
	vec3 tint = COLOR.rgb*(vec3(.93)+1.86*(coat-vec3(.687,.661,.638)));
	vec3 up = cross(NORMAL,across);
	ROUGHNESS = 0.87;
	if (style==1.0) {
		float y = wall.y/0.30;
		tint *= 1.0-0.31*seam(y,0.018,px.y/0.30)+0.09*seam(y-0.036,0.012,px.y/0.30);
		tint *= 1.0-0.14*seam(wall.x/3.6,0.0016,px.x/3.6);
		NORMAL = normalize(NORMAL+up*.16*seam(y+.035,.035,px.y/.30));
	} else if (style==2.0 || style==6.0) {
		// 가로 비늘판과 세로 널판. 비스듬히 보면 판 사이의 가는 틈부터 줄인다.
		vec2 board = style==6.0 ? wall.yx : wall;
		float width = style==6.0 ? .182 : .155;
		float y = board.y/width;
		float pixel = (style==6.0 ? px.x : px.y)/width;
		float edge = seam(y,.024,pixel);
		float grain_shift = fract(sin(floor(y)*37.12)*419.71);
		// 판마다 결의 시작을 달리한다. 옆판으로 넘어갈 때의 좌표 차이는 밉맵 계산에서 뺀다.
		vec2 timber = board/vec2(2.35,1.54);
		vec3 grain = textureGrad(wood,timber+vec2(grain_shift,grain_shift*.63),dFdx(timber),dFdy(timber)).rgb;
		float visible = 1.-smoothstep(.23,.78,pixel);
		vec3 fiber = grain-vec3(.254,.145,.073);
		tint = COLOR.rgb*clamp(vec3(1.46,1.34,1.13)+fiber*4.7,vec3(.67),vec3(2.1));
		tint *= 1.+(.37*grain_shift-.185)*visible;
		tint *= 1.-.52*edge+.125*seam(y-.064,.032,pixel);
		vec3 side = style==6.0 ? across : up;
		NORMAL = normalize(NORMAL+side*(.23*seam(y+.051,.041,pixel)-.18*seam(y-.054,.034,pixel)));
		if(style==6.0){
			float rib = seam(y/3.,.035,pixel/3.);
			tint *= 1.-.27*rib+.15*seam(y/3.-.018,.012,pixel/3.);
		}
	} else if (style==3.0) {
		vec2 t = wall/vec2(0.23,0.072);
		t.x += mod(floor(t.y),2.0)*0.5;
		float gap = max(seam(t.x,0.017,px.x/0.23),seam(t.y,0.052,px.y/0.072));
		float tile = fract(sin(dot(floor(t),vec2(13.19,3.74)))*733.51);
		tint *= (1.0-0.31*gap)*(1.+.16*(tile-.5)*light);
		ROUGHNESS = 0.53;
	} else if (style==4.0) {
		float flute = sin(wall.x*83.7758)*(1.0-smoothstep(0.01,0.038,px.x));
		tint *= .93+.092*flute;
		NORMAL = normalize(NORMAL+across*.36*flute);
		ROUGHNESS = 0.57;
	} else if (style==5.0) {
		tint *= 1.0-0.17*max(seam(wall.y/0.9,0.006,px.y/0.9),seam(wall.x/1.8,0.003,px.x/1.8));
	} else if (style==8.0) {
		// 구리판의 겹친 모서리와 판마다 조금씩 다른 녹청.
		vec2 sheet = wall/vec2(.91,.303);
		vec2 pixel = px/vec2(.91,.303);
		sheet.x += .5*mod(floor(sheet.y),2.);
		float patina = fract(sin(dot(floor(sheet),vec2(51.17,2.59)))*793.5)-.5;
		float fold = seam(sheet.y,.016,pixel.y);
		tint *= vec3(1.)+vec3(.43,.17,.11)*patina*light;
		tint *= 1.-.33*fold-.24*seam(sheet.x,.006,pixel.x);
		NORMAL = normalize(NORMAL+.24*up*seam(sheet.y-.023,.021,pixel.y));
		ROUGHNESS = .69+.13*patina*light;
	}
	if (style==7.0) {
		// 덧문 집의 접힌 판과 양 끝 세로 레일. 거리에 따라 가는 살을 부드럽게 지운다.
		float side = fract(UV.x);
		float rib = seam(UV.y/.108,.066,px.y/.108);
		float lip = seam(UV.y/.108-.093,.031,px.y/.108);
		float rail = 1.-smoothstep(.032,.046,min(side,.9075-side));
		tint = COLOR.rgb*mix(1.-.35*rib+.16*lip,.72,rail);
		ROUGHNESS = .62;
	}
	float part_far = parts_on*(1.-smoothstep(30.,55.,length(VERTEX)));
	if (part_far>0.) {
		// 판재는 나무, 구운 타일과 접은 철판은 칠한 쇠처럼 매끈하게, 나머지는 뿜어 붙인 회벽
		bool lying = style==2.;
		float made = lying || style==6. ? 1. : style==3. || style==4. || style==7. || style==8. ? 0. : 3.;
		vec4 look;
		vec3 lean;
		if (made==1.) {
			// 판마다 결의 시작을 달리하되 밉맵이 튀지 않게 넓은 자리 하나에서 옮긴다.
			vec2 plank = lying ? wall : wall.yx;
			look = part_look(parts,plank+vec2(floor(plank.y/(lying ? .155 : .182))*1.618,0.),1.);
			lean = lying ? across*look.x-up*look.y : up*look.x+across*look.y;
		} else {
			look = part_look(parts,vec2(wall.x,-wall.y),made);
			lean = across*look.x+up*look.y;
			if (style==3.) {
				// 타일은 한 장마다 조금씩 틀어져 붙어 볕을 저마다 다르게 튕긴다. 줄눈은 비치지 않는다.
				vec2 t = wall/vec2(.23,.072);
				t.x += mod(floor(t.y),2.)*.5;
				vec2 skew = fract(sin(vec2(dot(floor(t),vec2(91.7,17.3)),dot(floor(t),vec2(23.1,71.9))))*4375.5)-.5;
				float gap = max(seam(t.x,.017,px.x/.23),seam(t.y,.052,px.y/.072));
				lean = lean*.4+(across*skew.x+up*skew.y)*.045*(1.-smoothstep(.1,.6,px.y/.072));
				ROUGHNESS = mix(.34,.95,gap);
			}
		}
		NORMAL = normalize(NORMAL+lean*part_far);
		SPECULAR = .5*mix(1.,look.z,part_far);
		ROUGHNESS = clamp(ROUGHNESS+look.w*part_far,.2,1.);
	}
	// 정수부는 재질, 소수부는 벽별 음영 지도 좌표. 먼 거리에서는 얇은 음영을 줄인다.
	// 오래된 칠의 고르지 않은 바램. 세로 결은 멀리서 밉맵으로 흐려진다.
	vec3 wash = texture(plaster,wall*vec2(1.34,.19)).rgb;
	float streak = clamp((wash.g-.66)*2.4,-.22,.19)*light;
	float ao = style==7.0 ? 1.0 : texture(shade_map,vec2(fract(UV.x),UV.y)).r;
	float exposed = smoothstep(.53,.96,ao);
	tint *= 1.+streak*(.49+.8*(1.-exposed));
	if (style==2.0 || style==6.0) {
		// 볕과 비를 그대로 받는 판재는 처마 안쪽보다 조금 더 은빛으로 바랜다.
		float gray = dot(tint,vec3(.32,.57,.11));
		tint = mix(tint,vec3(gray)*vec3(1.2,1.21,1.24),exposed*(.25+streak));
	}
	// 볕에 바랜 회벽과 창턱 아래의 흙빛 빗자국. 벽별 음영에 맞추고 고운 결은 가까이서만 보인다.
	if (style==0. || style==1. || style==4. || style==5.) {
		float patch = texture(plaster,wall*vec2(.23,.13)+wash.r*.041).g;
		float bleach = smoothstep(.623,.703,patch)*exposed;
		float runoff = smoothstep(.09,.48,1.-ao-streak*.83+.65*(.65-patch));
		float grit = clamp((coat.g-.653)*1.55,-.18,.14);
		tint *= 1.+grit*light;
		tint *= mix(vec3(1.),vec3(1.12,1.078,1.026),bleach);
		tint *= mix(vec3(1.),vec3(.904,.812,.713),runoff*light*.68);
	}
	float weight = 1.0-0.7*smoothstep(28.0,78.0,length(VERTEX));
	ALBEDO = tint*mix(vec3(1.0),vec3(ao,ao*0.97+0.03,ao*0.88+0.12),weight);
}
