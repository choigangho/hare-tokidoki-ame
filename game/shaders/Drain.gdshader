shader_type spatial;
// 시멘트 도랑과 덮개
#define PART_KIND 2
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

// UV는 수로 중심에서의 거리와 굽이를 따라 잰 누적 거리(m).
void fragment() {
	float x = abs(UV.x);
	float t = UV.y*2.;
	float tile = floor(t);
	float a = abs(fract(t)-.5)*.5;
	float aa = clamp(fwidth(UV.y)*.55,.0008,.08);
	float ax = clamp(fwidth(UV.x)*.55,.0008,.05);
	float v = fract(sin(tile*3.741)*427.19);
	float grit = texture(grain,UV*4.84).r-.31;
	float broad = texture(grain,UV*vec2(1.6,.44)).g-.31;
	float streak = texture(grain,UV*vec2(6.3,.53)).r-.31;
	float wear = smoothstep(.0,.2,-broad-.58*grit);
	float rim = min(.177-x,.244-a);
	float chip = .009*smoothstep(.03,.19,grit+.54*broad);
	float panel = smoothstep(-aa,aa,.244-a-chip)*smoothstep(-ax,ax,.177-x-chip);
	float bevel = 1.-smoothstep(.002,.013+ax,rim-chip);
	float damp = smoothstep(.10,.185,x+.054*streak)*(.39+.61*wear);
	vec3 cover = mix(vec3(.113,.108,.097),vec3(.158,.158,.152),v);
	cover *= clamp(.98+1.68*grit+1.43*broad+.74*streak,.48,1.51);
	cover *= 1.-.37*damp-.27*bevel;
	// 손잡이 구멍을 따라 젖은 테가 남는다. 일부 교체판은 구멍이 짧다.
	float slot = length(vec2(max(0.,a-(v>.8 ? .018 : .032)),x-.117));
	float lip = 1.-smoothstep(.012,.024+ax,slot+.013*grit);
	cover *= (1.-.33*lip)*(.12+.88*smoothstep(.010-aa,.014+aa,slot));
	float rough = .87;
	if (mod(tile+3.,7.)<1.) {
		// 철제 덮개는 홈 안쪽과 햇빛 받는 살을 나누고 멀리서는 평균 색으로 모은다.
		float bar = abs(fract(t*13.)-.5);
		float fade = smoothstep(.004,.024,aa);
		float metal = mix(1.-smoothstep(.085,.185,bar),.27,fade);
		metal = max(metal,1.-smoothstep(.004-ax,.007+ax,abs(x-.073)));
		metal = max(metal,max(smoothstep(.15-ax,.157+ax,x),smoothstep(.223-aa,.232+aa,a)));
		vec3 zinc = vec3(.15,.166,.162)*(1.+1.54*grit+.92*streak);
		float rust = smoothstep(.06,.25,-grit-broad+.064*bevel);
		zinc = mix(zinc,vec3(.096,.049,.026),rust*.83);
		cover = mix(vec3(.012,.013,.012),zinc,metal);
		rough = .54+.34*rust;
	}
	vec3 seam = mix(vec3(.028,.024,.021),vec3(.09,.09,.083),smoothstep(.182-ax,.185+ax,x));
	ALBEDO = mix(seam*(.87+grit+broad),cover,panel);
	ROUGHNESS = rough;
}
