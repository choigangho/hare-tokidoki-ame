shader_type spatial;
#include "res://shaders/StonePlane.gdshaderinc"
#include "res://shaders/Carve.gdshaderinc"
#include "res://shaders/StoneSkin.gdshaderinc"
// 줄눈의 깊이(m)와 돌 한 칸의 크기(1 m 에 몇 칸)
const float CARVE_DEPTH = .042;
const vec2 RUBBLE = vec2(2.72,3.95);

uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// 굽은 담의 옆면에는 첫 단면부터 쌓아 온 거리를 사용한다.
uniform bool east_bank = false;
uniform bool garden_bank = false;
uniform bool bend_bank = false;
uniform vec3 rock_tint = vec3(1.);
uniform bool along_path = false;
// 첫 배수구의 좌표와 관 간격. 배수구가 없는 벽은 그대로 둔다.
uniform vec3 outlets = vec3(0.);
varying vec2 wall;
varying float upright;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	// F6에 새로 쌓은 석축 앞에서는 지형 경계의 기존 돌벽도 포장 아래로 내린다.
	if (!east_bank && p.x>91.65 && p.x<95.7 && p.z< -72.38 && p.z> -75.2 && p.y<31.18) {
		VERTEX.y -= max(0.,p.y-29.49);
	}
	vec3 n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	wall = stone_plane(p,n);
	upright = 1.-step(.7071,abs(n.y));
	if (along_path && UV.y>.5 && upright>.5) {
		wall.x = UV.x;
	}
}

vec3 stone_seed(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(.1031,.1030,.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy+p.yzz)*p.zyx);
}

// 눈길을 따라 내려가는 동안 둘레 아홉 돌의 자리를 다시 셈하지 않는다.
float rubble_top(vec2 q,vec2[9] spots) {
	float first = 9.;
	float second = 9.;
	for (int i=0;i<9;i++) {
		vec2 d = q-spots[i];
		float r = dot(d,d);
		second = min(second,max(first,r));
		first = min(first,r);
	}
	return smoothstep(.004,.115,(second-first)*.5);
}

void fragment() {
	vec3 grit = texture(grain,wall*.48).rgb;
	vec3 sand = texture(grain,wall*1.85).rgb;
	// 빗물이 고이는 세로 띠와 각 돌의 색을 분리해 여러 돌을 거쳐 흐르게 한다.
	vec3 wash = texture(grain,wall*vec2(.82,.109)).rgb;
	float run = smoothstep(.075,.174,wash.g+.35*(grit.g-.11));
	// 돌의 윤곽은 흐린 그림으로 휜다. 또렷한 그림으로 휘면 가장자리가 톱니처럼 뜯기고 틈이 흩어진다.
	vec3 bend = textureLod(grain,wall*.48,5.).rgb;
	vec3 sway = textureLod(grain,wall*vec2(.82,.109),5.).rgb;
	vec2 p = wall*RUBBLE + .68*vec2(bend.r,bend.b)+.48*sway.rg;
	p += .055*vec2(grit.r,sand.b);
	p.x += .16*sin(p.y*1.3);
	if (east_bank || garden_bank) {
		p += (bend.gb + sway.rg * .6 - vec2(.2)) * vec2(1.4,1.8);
	}
	vec3 across, up;
	carve_frame(VERTEX,NORMAL,wall,across,up);
	float close_by = carve_fade(VERTEX);
	vec2 slide = close_by>0. ? carve_slide(VERTEX,NORMAL,across,up)*RUBBLE*CARVE_DEPTH*close_by : vec2(0.);
	vec2 base = floor(p+slide*.5);
	vec2 spots[9];
	vec3 seeds[9];
	for (int i=0;i<9;i++) {
		vec2 k = base+vec2(float(i%3-1),float(i/3-1));
		seeds[i] = stone_seed(k);
		spots[i] = k+.5+(seeds[i].xy-.5)*vec2(.76,.58);
	}
	float under = 0.;
	vec3 sunk = NORMAL;
	if (close_by>0.) {
		slide /= float(CARVE_STEPS);
		for (int i=0;i<CARVE_STEPS;i++) {
			if (rubble_top(p,spots)>=1.-float(i)/float(CARVE_STEPS)) break;
			p += slide;
		}
		float here = rubble_top(p,spots);
		vec2 lean = vec2(rubble_top(p+vec2(.004*RUBBLE.x,0.),spots)-here,rubble_top(p+vec2(0.,.004*RUBBLE.y),spots)-here)/.004;
		sunk = normalize(NORMAL-(across*lean.x+up*lean.y)*CARVE_DEPTH*close_by*.8);
		// 위로 튀어나온 돌이 하늘을 가린 만큼 그 밑이 어둡다.
		under = max(0.,rubble_top(p+vec2(0.,.03*RUBBLE.y),spots)-here)*close_by;
	}
	float first = 9.;
	float second = 9.;
	vec2 face = vec2(0.);
	float tone = .5;
	float warm = .5;
	float own = .5;
	for (int i=0;i<9;i++) {
		vec2 d = p-spots[i];
		float r = dot(d,d);
		second = min(second,max(first,r));
		if (r<first) {
			first = r;
			face = d;
			tone = seeds[i].z;
			warm = seeds[i].x;
			own = seeds[i].y;
		}
	}
	float edge = (second-first)*.5;
	float blur = min(.25,length(fwidth(wall))*1.4);
	float joint = smoothstep(.009-blur,.027+blur,edge);
	float bevel = (1.-smoothstep(.02,.095+blur,edge))*clamp(face.y*1.65-.22,-.8,.55);
	vec3 color = mix(vec3(.115,.111,.103),vec3(.222,.211,.193),tone);
	color *= .38+grit*3.8+sand*1.95;
	color *= mix(vec3(.82,.91,1.04),vec3(1.11,1.015,.895),warm);
	color *= mix(vec3(.75,.719,.68),vec3(1.055),run);
	float rim = 1.-smoothstep(.014,.159+blur,edge);
	color *= 1.-rim*.18*(1.-run);
	// 통로 석축과 같은 알갱이, 정 자국, 벗겨진 자리. 눈길을 따라 밀린 만큼 함께 옮긴다.
	vec2 cut_slope = vec2(0.);
	float cut_seen = 1.-smoothstep(16.,24.,length(VERTEX));
	if (cut_seen>0.) {
		vec3 cut_color = color;
		float cut_soot;
		float cut_blot;
		float cut_speck;
		stone_skin(cut_color,p/RUBBLE+vec2(own*21.3,tone*9.7),wall,own,smoothstep(.0,.16,edge),.45,.75,cut_slope,cut_soot,cut_blot,cut_speck);
		color = mix(color,cut_color*1.16,cut_seen);
		cut_slope *= cut_seen*joint;
	}
	float near_weight = 1.-smoothstep(.045,.19,blur);
	ALBEDO = mix(vec3(.147,.138,.125)*(.68+grit*1.95+.12*run),mix(vec3(.055,.049,.041)*(.6+grit*3.),color*(1.+bevel),joint),near_weight);
	if (outlets.z > 0. && upright > .5) {
		float down = outlets.y-wall.y;
		float slot = (wall.x-outlets.x)/outlets.z;
		float dx = abs(fract(slot+.5)-.5)*outlets.z;
		float spread = .064+.072*max(0.,down)+.12*(wash.r-.12);
		float stain = (1.-smoothstep(.012,spread,dx))*smoothstep(-.03,.012,down);
		stain *= 1.-smoothstep(.11,.57+.14*sin(round(slot)*2.9),down);
		ALBEDO *= 1.-stain*clamp(.56-sand.g,.15,.54);
	}
	if (east_bank || garden_bank) {
		vec3 lime = vec3(.34,.295,.25)*(.62+grit*2.25+sand*1.25);
		ALBEDO = mix(ALBEDO*1.85,lime,.44) * clamp(.63 + sand.r * 2.6 + grit.b * 1.35,.62,1.55);
		if (garden_bank) {
			float moss = smoothstep(.16,.32,grit.r+wash.g*.62+.045*rim);
			ALBEDO = mix(ALBEDO*vec3(.82,.76,.67),vec3(.105,.13,.051),moss*.58);
		}
		if (bend_bank) {
			// 굽이의 거친 석축. 돌 가장자리의 얕은 파임과 물때를 살린다.
			float lip = (1.-smoothstep(.014,.12+blur,edge))*near_weight;
			ALBEDO *= rock_tint * (1.09 + .35*(tone-.5) + lip*(face.y*.72-.07));
			ALBEDO = mix(ALBEDO,vec3(.09,.103,.045),lip*smoothstep(.13,.27,wash.g+grit.r)*.27);
		}
		EMISSION = ALBEDO*.081;
	}
	ALBEDO *= 1.-.45*under;
	ROUGHNESS = .95;
	// 줄눈은 들어가고 돌의 배는 나온다. 가까이에서만 빛의 방향을 따라 돌린다.
	float seen = near_weight*(1.-smoothstep(12.,26.,length(VERTEX)));
	if (seen>0.) {
		float h = .034*smoothstep(0.,.17,edge)*(1.-close_by)+.05*grit.g+.02*sand.g;
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec3 a = cross(dy,NORMAL);
		vec3 b = cross(NORMAL,dx);
		float area = dot(dx,a);
		vec3 lean = sign(area)*(dFdx(h)*a+dFdy(h)*b);
		NORMAL = normalize(abs(area)*sunk-lean*seen);
	}
	NORMAL = normalize(NORMAL-across*cut_slope.x-up*cut_slope.y);
}
