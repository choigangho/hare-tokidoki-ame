shader_type spatial;
// 고양이 모형의 COLOR 는 색이 아니라 무늬 자리다. 붉은 칸을 줄무늬로 쓴다.
uniform vec3 base : source_color = vec3(.7,.5,.3);
uniform vec3 stripe : source_color = vec3(.3,.2,.1);
uniform float wet = 0.;
void fragment() {
	vec3 c = mix(base,stripe,smoothstep(.15,.6,COLOR.r));
	ALBEDO = c*mix(1.,.5,wet);
	ROUGHNESS = mix(.95,.4,wet);
}
