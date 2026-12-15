shader_type spatial;
uniform sampler2D concrete : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform mat4 yard;
uniform vec2 tires[6];
varying vec2 pos;

void vertex() {
	pos = (yard*MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment() {
	float stone = texture(concrete,pos*.61).r;
	float dust = texture(concrete,pos*.29).g;
	float shade = 0.;
	for (int i=0;i<6;i++) {
		vec2 d = (pos-tires[i])*vec2(1.45,.76);
		float r2 = dot(d,d);
		shade += .59*exp(-r2*158.)+.23*exp(-r2*8.);
	}
	float joint = abs(pos.x-6.52);
	float seam = 1.-smoothstep(.005,.012+fwidth(pos.x),joint);
	float back = 1.-smoothstep(-.52,.11,pos.y+.19*(stone-.48));
	vec3 cement = vec3(.32,.29,.245)*(.39+stone*.81+dust*.42);
	ALBEDO = cement*(1.-min(.85,shade))*(1.-.49*seam)*(1.-.45*back);
	ROUGHNESS = .9;
}
