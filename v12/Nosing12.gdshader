shader_type spatial;
varying vec3 local;
void vertex() {
	local = VERTEX;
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
	ALBEDO = vec3(0.374,0.341,0.273)*(1.0-0.52*groove*top);
	ROUGHNESS = 0.93;
}
