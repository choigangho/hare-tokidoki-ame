shader_type spatial;
// 원통 둘레는 한 바퀴, 높이는 밑동을 기준으로 미터 단위로 읽는다.
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// 자리마다 볕을 받는 정도에 맞춰 낮추는 색
uniform vec3 cast = vec3(1.);
varying float height;
varying vec2 sample_at;
varying float seed;

void vertex() {
	vec3 axis = MODEL_MATRIX[1].xyz;
	float length_m = length(axis);
	height = (VERTEX.y+.5)*length_m-(length_m>10. ? .60 : .39);
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	seed = fract(dot(MODEL_MATRIX[3].xz,vec2(.267,.716)));
	sample_at = vec2(UV.x+seed,p.y);
}

void fragment() {
	vec2 uv = sample_at;
	float stone = texture(grain,uv*vec2(1.,.93)).r-.31;
	float grit = texture(grain,uv*vec2(6.,5.)).g-.31;
	float streak = texture(grain,uv*vec2(3.,.29)).r-.31;
	float rain = smoothstep(-.06,.17,-streak+.34*stone);
	float dust = 1.-smoothstep(.03,.46,height+.51*grit+.71*stone);
	float strip = abs(fract(UV.x*2.+.32)-.5);
	float seam = 1.-smoothstep(.0,.004+fwidth(strip),strip);
	vec3 tint = mix(vec3(.195,.192,.181),vec3(.248,.242,.227),seed);
	tint *= clamp(1.+2.12*stone+1.65*grit-.23*rain,.42,1.48);
	tint *= mix(vec3(1.),vec3(.59,.5,.41),dust);
	ALBEDO = tint*cast*(1.-.16*seam);
	ROUGHNESS = .88;
}
