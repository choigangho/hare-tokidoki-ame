shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/Breeze.gdshaderinc"

void vertex() {
	VERTEX += sway(VERTEX,MODEL_MATRIX,UV.x,TIME);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = .91;
}
