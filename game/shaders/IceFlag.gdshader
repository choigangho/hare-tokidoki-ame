shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/Breeze.gdshaderinc"

// 윗부분은 양옆을 팽팽히 고정한다. 파도가 찍힌 아랫단만 바람에 들린다.
void vertex() {
	float lift = smoothstep(.59,1.,UV.y);
	float phase = wx_run.z*2.25+UV.x*4.6-UV.y*3.8;
	float wind = breeze_late(MODEL_MATRIX[3].xyz,.21*UV.y);
	VERTEX.z += lift*(.10*wind*across_cloth(MODEL_MATRIX)+.021*sin(phase));
	VERTEX.y += lift*(.012*wind+.009*cos(phase));
	NORMAL = normalize(vec3(-.2*lift*cos(phase),.23*lift,1.));
}

void fragment() {
	vec3 navy = vec3(.018,.106,.22);
	vec3 linen = vec3(.96,.892,.73);
	vec3 dye = mix(navy,linen,smoothstep(.052,.061,UV.y));
	for(int i=0;i<3;i++){
		float band = UV.y-.708-.099*float(i)-.044*sin(13.*UV.x+float(i)*2.);
		float aa = max(.003,fwidth(band)*.55);
		dye = mix(dye,navy,smoothstep(-aa,aa,band));
		dye = mix(dye,linen,1.-smoothstep(.005,.005+aa,abs(band-.025)));
	}
	ALBEDO = dye;
	EMISSION = dye*.24;
	if(!FRONT_FACING) NORMAL = -NORMAL;
}
