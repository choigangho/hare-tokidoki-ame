shader_type spatial;
// 차도에 때운 자국. 색은 꼭짓점에서 받고, 그늘에서는 차도(Ground.gdshader)와 똑같이 조금 띄운다.
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

void fragment() {
	ALBEDO = COLOR.rgb*texture(grain,UV).rgb;
	EMISSION = ALBEDO*.45;
	ROUGHNESS = .96;
	SPECULAR = .18;
}
