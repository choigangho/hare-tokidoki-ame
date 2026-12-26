shader_type spatial;
// 칠한 쇠
#define PART_KIND 0
render_mode cull_disabled;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
void fragment() {
	vec2 uv = UV;
	float fine = texture(grain,uv*3.7).r-.31;
	float wash = texture(grain,uv*vec2(1.94,.26)).g-.31;
	float wear = texture(grain,uv*.42).r-.31;
	float lip = min(abs(uv.y-.377),abs(uv.y-.699));
	float edge = 1.-smoothstep(.0,.022,lip+.046*fine);
	float joint = abs(fract((uv.x+.32)*.25)-.5)*4.;
	float line = 1.-smoothstep(.001,.005+fwidth(uv.x),joint);
	float stain = smoothstep(.01,.18,-wash-.5*wear);
	float chips = smoothstep(.12,.186,-fine-.42*wear+.12*edge+.05*line);
	vec3 coat = vec3(.53,.535,.485)*clamp(1.+.56*fine+.57*wear-.21*stain-.18*edge-.38*line,.34,1.26);
	ALBEDO = mix(coat,vec3(.166,.092,.044),chips*.84);
	ROUGHNESS = .54+.35*chips;
}
