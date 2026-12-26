shader_type spatial;
uniform sampler2D stones : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool base = false;
uniform vec3 tone = vec3(1.);
varying vec2 ground;
varying vec2 local_m;
varying float east;
#include "res://shaders/StoneRelief.gdshaderinc"
void vertex() {
	// 침목마다 놓인 상자만 아래로 넓힌다. 두 선로 사이의 바탕은 원래 지형 그대로 둔다.
	local_m = VERTEX.xz*vec2(.62,2.91);
	if (!base && VERTEX.y<0.) VERTEX.z *= 1.34;
	vec3 world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	// 지하도 입구의 옹벽에서 침목 밑 자갈 사면을 마감한다.
	if (!base && world.x>87.55 && world.x<94.62 && world.z< -19.80 && world.z> -21.5) {
		world.z = -19.80;
		VERTEX = (inverse(MODEL_MATRIX)*vec4(world,1.)).xyz;
	}
	// 육교 부근 자갈은 쇳가루로 붉게 녹슬었다(N232·N264·N268·N272).
	east = smoothstep(224.,238.,world.x);
	ground = world.xz*.39+world.y*vec2(.12,.19);
}
void fragment() {
	vec3 rock = texture(stones,ground).rgb;
	float luma = dot(rock,vec3(.3,.56,.14));
	vec3 stone = mix(rock,vec3(luma),.44)*vec3(.96,.89,.84);
	float patch_rust = .55+.45*smoothstep(.12,.42,texture(stones,ground*.13).g);
	stone = mix(stone,vec3(luma)*vec3(1.22,.66,.34),east*patch_rust*.85);
	// 역과 건널목 둘레의 자갈은 갈색이다. 육교 쪽은 위의 녹빛을 그대로 쓴다.
	stone *= mix(tone,vec3(1.),east);
	if (base) {
		ALBEDO = stone*.75;
	} else {
		float edge = max(abs(local_m.x)-.1065,abs(local_m.y)-1.04);
		float oxide = 1.-smoothstep(.021,.24,abs(abs(local_m.y)-.5335));
		stone *= mix(.34,1.,smoothstep(-.022,.107,edge));
		ALBEDO = mix(stone,stone*vec3(1.,.54,.34),oxide*.83);
	}
	ROUGHNESS = .98;
	NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*stone_relief(stones,ground,.39,length(VERTEX)));
}
