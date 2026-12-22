shader_type spatial;
// 물이 고이는 양끝은 짙고 가운데는 발걸음으로 골재가 드러난다.
uniform sampler2D cement : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock : source_color, filter_linear_mipmap, repeat_enable;
uniform bool garden = false;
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
	vec3 color = vec3(.133,.123,.116)*(.36+base*1.04+grit*4.6+speck*5.8);
	color *= 1.-.26*shade-.39*corners+.12*polish;
	float puddle = texture(rock,p.xz*.42).g;
	float damp = smoothstep(.18,.44,puddle+.72*grit+.13*corners)*top;
	float edge = smoothstep(.44,.5,local.z)*top;
	color *= 1.-.36*damp+.21*edge;
	ALBEDO = color*(.61+.53*top);
	if (garden) {
		float grit2 = texture(rock,uv*7.3).g;
		ALBEDO *= vec3(1.38,1.19,1.02)*clamp(.75+grit2*3.8,.7,1.55);
		ALBEDO *= mix(.62,1.18,top);
		EMISSION = ALBEDO*vec3(.076,.05,.034);
	}
	float relief = speck+.5*grit;
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
	vec3 a = cross(dy,NORMAL), b = cross(NORMAL,dx);
	float det = dot(dx,a);
	NORMAL = normalize(max(abs(det),.0000001)*NORMAL - sign(det)*.006*(dFdx(relief)*a+dFdy(relief)*b));
	ROUGHNESS = .88-.17*polish-.39*damp;
}
