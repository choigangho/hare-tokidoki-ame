shader_type spatial;
uniform sampler2D grit : source_color, filter_linear_mipmap, repeat_enable;
varying vec2 panel;
void vertex(){
	panel = (MODEL_MATRIX*vec4(VERTEX,1.)).zy;
}
void fragment(){
	// 미닫이의 세로 골유리. 하늘빛은 위쪽, 실내 그림자는 아래쪽에 남긴다.
	float grain = texture(grit,panel*4.16).r;
	float high = smoothstep(7.54,9.,panel.y);
	float fade = 1.-smoothstep(.003,.013,fwidth(panel.x));
	float line = sin(panel.x*408.+grain*.93);
	float ripple = 1.+.23*(grain-.31)+.09*line*fade;
	vec3 tone = mix(vec3(.061,.071,.066),vec3(.27,.314,.313),high);
	float shine = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	ALBEDO = tone*ripple+vec3(.15,.18,.20)*shine;
	ROUGHNESS = .42;
}
