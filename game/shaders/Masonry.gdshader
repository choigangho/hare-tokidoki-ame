shader_type spatial;
#include "res://shaders/StonePlane.gdshaderinc"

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

void fragment() {
	vec3 grit = texture(grain,wall*.48).rgb;
	vec3 sand = texture(grain,wall*1.85).rgb;
	// 빗물이 고이는 세로 띠와 각 돌의 색을 분리해 여러 돌을 거쳐 흐르게 한다.
	vec3 wash = texture(grain,wall*vec2(.82,.109)).rgb;
	float run = smoothstep(.075,.174,wash.g+.35*(grit.g-.11));
	vec2 p = wall*vec2(2.72,3.95) + .68*vec2(grit.r,sand.b)+.48*wash.rg;
	p.x += .16*sin(p.y*1.3);
	if (east_bank || garden_bank) {
		p += (grit.gb + wash.rg * .6 - vec2(.2)) * vec2(1.4,1.8);
	}
	vec2 base = floor(p);
	vec2 f = fract(p);
	float first = 9.;
	float second = 9.;
	vec2 face = vec2(0.);
	float tone = .5;
	float warm = .5;
	for(int y=-1;y<=1;y++){
		for(int x=-1;x<=1;x++){
			vec2 k = vec2(float(x),float(y));
			vec3 seed = stone_seed(base+k);
			vec2 d = f-k-.5-(seed.xy-.5)*vec2(.76,.58);
			float r = dot(d,d);
			second = min(second,max(first,r));
			if(r<first){
				first = r;
				face = d;
				tone = seed.z;
				warm = seed.x;
			}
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
	ROUGHNESS = .95;
	// 줄눈은 들어가고 돌의 배는 나온다. 가까이에서만 빛의 방향을 따라 돌린다.
	float seen = near_weight*(1.-smoothstep(12.,26.,length(VERTEX)));
	if (seen>0.) {
		float h = .034*smoothstep(0.,.17,edge)+.05*grit.g+.02*sand.g;
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec3 a = cross(dy,NORMAL);
		vec3 b = cross(NORMAL,dx);
		float area = dot(dx,a);
		vec3 lean = sign(area)*(dFdx(h)*a+dFdy(h)*b);
		NORMAL = normalize(abs(area)*NORMAL-lean*seen);
	}
}
