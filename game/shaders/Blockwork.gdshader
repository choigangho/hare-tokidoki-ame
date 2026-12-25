shader_type spatial;
#include "res://shaders/StonePlane.gdshaderinc"
#include "res://shaders/Carve.gdshaderinc"
// 줄눈의 깊이(m)와 돌 한 칸의 크기
const float CARVE_DEPTH = .038;
const float BLOCKS = 1.93;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 wall;

void vertex() {
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	wall = stone_plane(p,n);
}

// 돌 앞면 1, 줄눈 바닥 0. 모서리는 닳아 둥글다.
float block_top(vec2 q) {
	vec2 a = abs(fract(q)-.5);
	return smoothstep(.006,.085,.5-max(a.x,a.y));
}

vec2 block_way(vec2 at) {
	return vec2(at.x+at.y,at.y-at.x)*BLOCKS;
}

void fragment() {
	vec3 rough = texture(grain,wall*.62).rgb;
	// 돌마다 크기와 각이 조금씩 다르게, 흐린 그림으로 줄눈을 완만하게 휜다.
	vec3 bend = textureLod(grain,wall*.31,5.).rgb;
	vec2 q = block_way(wall) + 1.1*bend.rg + .07*rough.rg;
	float blur = min(.25,.5*length(fwidth(q)));
	vec3 across, up;
	carve_frame(VERTEX,NORMAL,wall,across,up);
	float close_by = carve_fade(VERTEX);
	float under = 0.;
	if (close_by>0.) {
		vec2 slide = block_way(carve_slide(VERTEX,NORMAL,across,up))*CARVE_DEPTH*close_by/float(CARVE_STEPS);
		for (int i=0;i<CARVE_STEPS;i++) {
			if (block_top(q)>=1.-float(i)/float(CARVE_STEPS)) break;
			q += slide;
		}
		float here = block_top(q);
		vec2 lean = vec2(block_top(q+block_way(vec2(.004,0.)))-here,block_top(q+block_way(vec2(0.,.004)))-here)/.004;
		NORMAL = normalize(NORMAL-(across*lean.x+up*lean.y)*CARVE_DEPTH*close_by*.8);
		// 위로 튀어나온 돌이 하늘을 가린 만큼 그 밑이 어둡다.
		under = max(0.,block_top(q+block_way(vec2(0.,.03)))-here)*close_by;
	}
	vec2 cell = floor(q);
	vec2 f = fract(q)-.5;
	vec2 a = abs(f);
	float edge = .5-max(a.x,a.y);
	float tone = fract(52.982*fract(dot(cell,vec2(.06711,.00584))));
	float seam = smoothstep(.009-blur,.031+blur,edge);
	float lip = (1.-smoothstep(.025,.085+blur,edge))*sign(f.x+f.y);
	vec3 block = mix(vec3(.112,.109,.103),vec3(.19,.18,.16),tone);
	block *= (.64+rough*3.55)*(1.+.26*lip);
	vec3 color = mix(vec3(.045,.042,.036),block,seam);
	ALBEDO = mix(color,vec3(.136,.13,.118)*(.64+rough*3.55),smoothstep(.09,.25,blur));
	ALBEDO *= 1.-.45*under;
	ROUGHNESS = .94;
}
