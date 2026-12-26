shader_type spatial;
// 시멘트 문턱
#define PART_KIND 2
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying float up;

void vertex() {
	up = (mat3(MODEL_MATRIX)*NORMAL).y;
}

void fragment() {
	float d = UV.y;
	float pixel = max(.0001,fwidth(d));
	vec3 grit = texture(grain,UV*.92).rgb;
	vec3 tone = COLOR.rgb*(.56+grit*1.32);
	if(up>.9) {
		float slots = abs(fract((d-.042)/.016+.5)-.5)*.016;
		float cut = 1.-smoothstep(.002-.5*pixel,.002+.5*pixel,slots);
		float band = smoothstep(.032,.04,d)*(1.-smoothstep(.078,.086,d));
		tone *= 1.-.55*band*mix(cut,.25,smoothstep(.006,.017,pixel));
		tone *= 1.-.22*smoothstep(.21,.43,d);
	} else {
		tone *= .59+.41*smoothstep(-.19,-.035,d);
	}
	ALBEDO = tone;
	ROUGHNESS = .92;
}
