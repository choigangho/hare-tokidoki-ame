shader_type spatial;
// 대합실 뒷판과 옆판. 골 사이로 흐른 빗물이 아랫단과 고정 나사 둘레에 남는다.
uniform sampler2D grit : source_color, filter_linear_mipmap, repeat_enable;
varying vec2 panel;
varying float side;
void vertex() {
	side = step(.7,abs(NORMAL.x));
	panel = vec2(mix(VERTEX.x,VERTEX.z,side),VERTEX.y);
}

void fragment() {
	float detail = texture(grit,panel*1.6).r;
	float streak = texture(grit,panel*vec2(1.94,.127)).g;
	float sheet = panel.x+mix(1.2,.65,side);
	float wave = sheet*16.;
	float fade = 1.-smoothstep(.16,.65,fwidth(wave));
	float rib = cos(wave*6.2831853)*fade;
	float base = 1.-smoothstep(.105,.54,panel.y);
	float edge = 1.-smoothstep(.09,.36,min(sheet,mix(2.4,1.05,side)-sheet));
	float overlap = abs(fract(sheet/.75+.5)-.5);
	float seam = 1.-smoothstep(.001,.009+fwidth(sheet),overlap*.75);
	float dx = abs(fract(wave*.25)-.5)*.25;
	float dy = abs(panel.y-1.)-.76;
	float screw = 1.-smoothstep(.005,.008+fwidth(panel.y),length(vec2(dx,dy)));
	float stain = (1.-smoothstep(.005,.02,dx))*(1.-smoothstep(.0,.16,abs(dy)));
	float wash = smoothstep(.04,.24,.32-streak+.44*(.28-detail));
	vec3 metal = vec3(.337,.432,.407)*(.92+.13*rib+.21*streak+.22*detail);
	metal *= 1.-.22*base-.16*edge-.27*seam;
	metal = mix(metal,vec3(.249,.116,.062),wash*(.59*base+.34*stain+.08));
	ALBEDO = mix(metal,vec3(.11,.127,.12),screw*fade);
	ROUGHNESS = .68+.21*wash;
}
