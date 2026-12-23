shader_type spatial;
// 셔터 골 간격이 화면 한 픽셀에 가까워지면 줄을 평균색으로 바꾼다.
uniform vec3 enamel : source_color;
varying float height;
void vertex() {
	height = (MODEL_MATRIX * vec4(VERTEX,1.)).y;
}
void fragment() {
	float band = height/.068;
	float fade = 1.-smoothstep(.18,.62,fwidth(band));
	float rib = cos(6.2831853*band);
	ALBEDO = enamel*(.93+fade*(.088*rib-.043*cos(12.5663706*band)));
	ROUGHNESS = .68;
}
