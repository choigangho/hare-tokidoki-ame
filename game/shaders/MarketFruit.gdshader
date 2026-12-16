shader_type spatial;
// 그늘 속에서도 열매의 아래쪽과 꼭지가 구별되도록 하늘빛과 껍질의 작은 반점을 남긴다.
varying vec3 local;
varying float sky;
void vertex(){
	local = VERTEX*20.;
	sky = (mat3(MODEL_MATRIX)*NORMAL).y;
}
void fragment(){
	vec3 n = normalize(local);
	float calyx = length(n.xz)*(1.+.22*cos(5.*atan(n.z,n.x+.0001)));
	float stem = (1.-smoothstep(.105,.22,calyx))*step(.8,n.y);
	float pores = fract(sin(dot(floor(n*27.),vec3(13.53,47.29,9.13)))*4391.23);
	float bounce = smoothstep(-.85,.96,sky);
	vec3 peel = COLOR.rgb*(.47+1.15*bounce)*(.94+.1*pores);
	vec3 tint = mix(peel,vec3(.074,.15,.023),stem);
	ALBEDO = tint;
	EMISSION = tint*vec3(.26,.18,.083);
	ROUGHNESS = .67;
}
