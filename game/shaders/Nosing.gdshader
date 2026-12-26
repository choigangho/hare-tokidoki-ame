shader_type spatial;
// 시멘트 디딤판
#define PART_KIND 2
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 local;
varying vec2 world;
void vertex() {
	local = VERTEX;
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment() {
	// 상자 폭 안에 세 줄을 새긴다. 멀리서 좁아진 홈은 평균 명암으로 합친다.
	float u = local.x*4.4;
	float dx = max(0.001,fwidth(u));
	float dist = abs(fract(u+0.5)-0.5);
	float groove = 1.0-smoothstep(0.14-dx*0.5,0.14+dx*0.5,dist);
	groove = mix(groove,0.27,smoothstep(0.32,1.0,dx));
	groove *= 1.0-smoothstep(1.45,1.85,abs(u));
	float top = smoothstep(0.45,0.5,local.y);
	float fleck = texture(grain,world*3.12).r-.31;
	float blot = texture(grain,world*.64).g-.31;
	float polish = 1.-smoothstep(.11,.46,abs(local.z)+.41*blot+.17*fleck);
	float shade = 1.-(.61-.16*polish)*groove*top;
	shade *= clamp(.85+1.45*fleck+1.19*blot,.46,1.24)*(.72+.32*polish);
	ALBEDO = vec3(.359,.334,.295)*shade;
	ROUGHNESS = .94-.22*polish*top;
}
