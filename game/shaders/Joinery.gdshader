shader_type spatial;
// 재료의 결(PartCoat.gdshaderinc)
#define PART_KIND 1
uniform sampler2D timber : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 paint : source_color;
varying vec2 board;
varying float edge;
void vertex(){
	vec3 extent = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 local = VERTEX*extent;
	vec2 face = abs(NORMAL.z)>.5 ? local.xy : (abs(NORMAL.x)>.5 ? local.zy : local.xz);
	vec2 dim = abs(NORMAL.z)>.5 ? extent.xy : (abs(NORMAL.x)>.5 ? extent.zy : extent.xz);
	vec2 seed = MODEL_MATRIX[3].xy+MODEL_MATRIX[3].zz*.41;
	board = (dim.y>dim.x ? face.yx : face)/vec2(1.57,.97)+seed;
	edge = VERTEX.y+.5;
}
void fragment(){
	vec3 grain = texture(timber,board).rgb;
	vec3 tint = paint.rgb*clamp(vec3(1.03)+(grain-vec3(.254,.145,.073))*3.4,vec3(.58),vec3(1.59));
	ALBEDO = tint*mix(.78,1.,smoothstep(.0,.19,edge));
	ROUGHNESS = .74;
}
