shader_type spatial;
render_mode cull_disabled;
#include "res://Breeze12.gdshaderinc"

void vertex() {
	VERTEX += sway(VERTEX,MODEL_MATRIX,UV.x,TIME);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = .91;
}
