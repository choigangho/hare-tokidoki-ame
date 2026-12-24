shader_type spatial;
// 세로로 골이 진 젖빛 유리. 안쪽 조명은 흐린 띠로만 비친다.
varying vec3 place;
void vertex(){
	place = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float x = place.x+place.z;
	float pane = abs(fract(x*.37)-.5);
	float light = exp(-8.*abs(place.y-19.86)) * (1.-smoothstep(.09,.31,pane));
	float fine = cos(x*224.)*(1.-smoothstep(.004,.022,fwidth(x)));
	float reflection = pow(max(1.-abs(dot(VIEW,NORMAL)),0.),3.);
	float gloss = .82+.11*sin(x*1.64)+.07*fine;
	ALBEDO = vec3(.27,.394,.39)*gloss;
	EMISSION = vec3(.067,.087,.086)*(.7+reflection)+vec3(.38,.261,.126)*light;
	ROUGHNESS = .51;
}
