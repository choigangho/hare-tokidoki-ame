shader_type spatial;
render_mode unshaded;
void fragment() {
	vec2 p = UV*vec2(1.91,.79);
	float sun = sin(p.x*28.+.8*sin(17.*p.y+TIME*.8)+TIME*1.4);
	float ray = sin((p.x-p.y*.14)*11.+sun*.45+TIME*.57);
	vec3 water = mix(vec3(.12,.47,.42),vec3(.008,.069,.095),smoothstep(.0,.74,p.y));
	water *= .94+.084*ray+.052*sun;
	float bubbles = 0.;
	for (int i=0;i<8;i++) {
		float j = float(i);
		float y = fract(j*.387-TIME*(.22+.018*j))*.79;
		float x = .206+.027*sin(y*16.+j)+.011*sin(j*15.);
		float d = length(p-vec2(x,y));
		bubbles += 1.-smoothstep(.0005,.0027,abs(d-.0035-.0015*sin(j*4.)));
	}
	ALBEDO = water+vec3(.21,.31,.29)*bubbles;
}
