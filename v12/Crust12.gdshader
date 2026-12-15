shader_type spatial;
// 한 덩이의 단위 구 좌표로 밑면과 구운 껍질의 경계를 잡는다.
varying vec3 loaf;
varying float batch;

void vertex() {
	loaf = VERTEX;
	batch = fract(float(INSTANCE_ID)*.618034);
	VERTEX.y = max(VERTEX.y,-.71);
}

void fragment() {
	vec3 p = loaf;
	float toasted = smoothstep(.03,.96,p.y+.25*(batch-.5)+.09*p.x);
	vec3 crust = mix(vec3(.92,.45,.135),vec3(.49,.115,.024),toasted);
	crust *= (.65+.35*smoothstep(-.72,-.18,p.y))*(.84+.25*batch);
	// 몇 덩이만 윗면에 비스듬히 칼집을 낸다.
	float cut = abs(p.x+.41*p.z-.09);
	float width = max(.012,fwidth(cut));
	float score = (1.-smoothstep(.08-width,.08+width,cut))*smoothstep(.48,.83,p.y);
	if (batch>.48) {
		crust = mix(crust,vec3(1.,.66,.29),score);
	}
	ALBEDO = crust;
	EMISSION = crust*(.11+.37*smoothstep(-.67,.65,p.y));
	ROUGHNESS = .56;
}
