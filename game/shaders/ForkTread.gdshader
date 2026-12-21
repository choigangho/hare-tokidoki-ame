shader_type spatial;
// 물이 고이는 양끝은 짙고 가운데는 발걸음으로 골재가 드러난다.
uniform sampler2D cement : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 p;
varying vec3 local;
varying float top;
void vertex(){
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	local = VERTEX;
	top = abs(normalize(MODEL_NORMAL_MATRIX*NORMAL).y);
}
void fragment(){
	vec2 uv = top>.6 ? p.xz : vec2(p.x+p.z,p.y);
	float grit = texture(rock,uv*1.44).g;
	float speck = texture(rock,uv*4.6).r;
	float base = texture(cement,uv*.85).r;
	float corners = smoothstep(.28,.51,abs(local.x)+grit*.37);
	float lip = smoothstep(.34,.50,local.z);
	float shade = top>.6 ? smoothstep(.16,.50,-local.z) : 1.-smoothstep(.30,.42,local.y);
	float polish = lip*(1.-corners);
	vec3 color = vec3(.133,.123,.116)*(.36+base*.82+grit*2.4+speck*2.35);
	color *= 1.-.26*shade-.39*corners+.12*polish;
	ALBEDO = color*(.49+.51*top);
	ROUGHNESS = .92-.22*polish-.08*grit;
}
