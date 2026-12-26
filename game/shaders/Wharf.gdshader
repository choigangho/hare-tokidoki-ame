shader_type spatial;
// 재료의 결(PartCoat.gdshaderinc)
#define PART_KIND 2
// 부두에 타설한 콘크리트와 가장자리의 소금 자국. UV는 해안도로에 맞춘 미터 좌표.
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 lights;
varying float up;
void vertex(){
	up = NORMAL.y;
}
float box_distance(vec2 p,vec2 half_size){
	return length(max(abs(p)-half_size,vec2(0.)));
}
void fragment(){
	vec2 p = UV;
	float grain = texture(stone,p*.64).r;
	float salt = texture(grit,p*.24).g;
	float fine = texture(grit,p*1.83).r;
	vec2 f = (.5-abs(fract((p-vec2(18.,6.))/vec2(3.,3.5))-.5))*vec2(3.,3.5);
	float line = min(f.x,f.y);
	float aa = max(fwidth(line),.002);
	float seam = 1.-smoothstep(.003,.013+aa,line);
	float edge = p.x>0. ? (p.x<46. ? 20. : 45.) : (p.x> -29. ? 18. : 43.);
	float spray = 1.-smoothstep(.12,2.28,edge-p.y+salt*.68);
	float stain = (1.-smoothstep(.015,.22,line+fine*.16))*(.16+salt*.38);
	vec2 local = p-(p.x>0.?vec2(24.,14.):vec2(-55.,34.));
	float occlusion = 0.;
	if(local.x> -1. && local.x<16. && abs(local.y)<3.6){
		float x = abs(fract(local.x/3.+.5)-.5)*3.;
		float base = box_distance(vec2(x,abs(local.y)-2.),vec2(.146));
		occlusion = .79*exp(-base*9.)+.29*exp(-box_distance(local-vec2(7.5,-1.66),vec2(7.5,.31))*4.);
		occlusion += .09*(1.-smoothstep(1.9,3.45,abs(local.y)));
	}
	vec2 tower = p-(p.x>0.?lights.xy:lights.zw);
	float foot = box_distance(tower,vec2(1.175));
	occlusion += .77*exp(-foot*7.)+.18*(1.-smoothstep(.12,1.,foot+salt*.55));
	vec3 stone_color = mix(vec3(.32,.307,.276),vec3(.21,.23,.228),.48*spray+.27*grain);
	stone_color *= clamp(.54+.57*grain+.71*salt+.62*fine,.62,1.35);
	stone_color *= (1.-stain-.46*seam)*(1.-min(.83,occlusion));
	if(p.x>18. && p.x<43.){
		// 물가에서 한 걸음 물린 낡은 노란 선.
		float distance_to_line = abs(p.y-18.3);
		float stripe = 1.-smoothstep(.038,.052+fwidth(distance_to_line),distance_to_line);
		float wear = smoothstep(.035,.17,fine+.41*grain);
		stone_color = mix(stone_color,vec3(.77,.50,.13),stripe*.74*wear);
	}
	ALBEDO = mix(COLOR.rgb,stone_color,step(.6,up));
	ROUGHNESS = .87;
}
