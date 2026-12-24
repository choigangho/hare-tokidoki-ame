shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/Breeze.gdshaderinc"
void vertex(){
	float wind = sin(wx_run.z*1.37+VERTEX.z*3.8)+.36*sin(wx_run.z*2.4+VERTEX.y*5.);
	VERTEX.x += .005*wind*(.5+1.5*breeze((MODEL_MATRIX*vec4(VERTEX,1.)).xyz));
}
void fragment(){
	ALBEDO = COLOR.rgb;
	ROUGHNESS = .58;
	EMISSION = COLOR.rgb*.104;
	BACKLIGHT = COLOR.rgb*.33;
}
