shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/Breeze.gdshaderinc"
uniform sampler2D foliage : source_color, filter_linear_mipmap, repeat_enable;
uniform float canopy_height;
uniform float cutoff;
uniform vec3 transmission : source_color = vec3(.35,.412,.216);

void vertex() {
	float reach = smoothstep(.05,1.,VERTEX.y / canopy_height);
	VERTEX += sway(VERTEX,MODEL_MATRIX,reach * min(.072,canopy_height*.032),TIME);
}

void fragment() {
	vec4 texel = texture(foliage,UV);
	ALBEDO = texel.rgb;
	ALPHA = texel.a;
	ALPHA_SCISSOR_THRESHOLD = cutoff;
	ROUGHNESS = .93;
	BACKLIGHT = transmission;
}
