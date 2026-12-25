shader_type spatial;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

uniform bool plaster = false;
// 돌의 바탕 밝기
uniform float pale = 1.;
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec2 p = UV;
	vec3 grit = texture(grain,p*2.24).rgb;
	float damp = texture(grain,p*.36).g;
	float dust = texture(grain,p*vec2(.84,1.37)).r;
	float close = 1.-smoothstep(.008,.036,length(fwidth(p)));
	float fleck = smoothstep(.08,.19,abs(grit.r-.31)+abs(dust-.31)*.56);
	float wash = smoothstep(.17,.41,damp+.68*(dust-.31));
	float wear = clamp(.78+2.68*(grit.r-.31)+1.52*(dust-.31)+.32*wash,.32,1.32);
	vec3 stone = COLOR.rgb*pale*mix(vec3(.46,.49,.53),vec3(.71,.70,.67),wash);
	float grit2d = texture(grain,mat2(vec2(.72,.69),vec2(-.69,.72))*p*5.1).b;
	float pit = smoothstep(.32,.48,grit2d+abs(grit.r-.31));
	ALBEDO = stone*wear*(1.-.42*close*fleck)*clamp(.96+4.2*(grit2d-.31)-.82*pit,.47,1.22);
	if (plaster) {
		// N281 담의 꺾인 미장 보수선과 기와 아래 빗물 자국.
		vec2 wall = vec2(dot(world.xz,vec2(.655,.756)),world.y);
		float grit2 = texture(grain,wall*2.8).r-.31;
		float stain = texture(grain,wall*vec2(1.5,.14)).g-.31;
		float u = wall.x + 16.5 + grit2*.13;
		float y = wall.y-33.08 + grit2*.14+.04*sin(u*3.1);
		float band = min(abs(y),min(abs(u+.68),abs(u-1.03))+.5*max(0.,-y));
		float patch = (1.-smoothstep(.06,.13,band))*(1.-smoothstep(1.,1.22,u));
		vec3 lime = mix(vec3(.375,.36,.335),vec3(.24,.251,.246),patch);
		ALBEDO = lime*clamp(.85+grit2*1.27+stain*1.26,.42,1.12);
	}
	ROUGHNESS = .95;
}
