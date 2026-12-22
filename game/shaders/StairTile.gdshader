shader_type spatial;
// 육교 계단과 참의 타일. 육교 좌표로 칸을 나누어 부재 경계에서 끊기지 않는다.
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform mat4 bridge_inverse;
uniform float rise = .1555;
uniform float base = 3.36;
uniform float cell = .128;
uniform bool flat_tile = false;
varying vec3 p;
varying vec3 face;

void vertex() {
	mat4 axis = bridge_inverse*MODEL_MATRIX;
	p = (axis*vec4(VERTEX,1.)).xyz;
	face = normalize(mat3(axis)*NORMAL);
}

void fragment() {
	bool tread = abs(face.y)>.6;
	float broad = texture(grain,(tread?p.xz:p.zy)*.47).r;
	float fine = texture(grain,(tread?p.xz:p.zy)*2.6).r;
	vec2 q = tread ? p.xz/cell : vec2((p.y-base)/rise*1.5,p.z/cell);
	float row = tread ? floor(q.x) : floor((p.y-base+.001)/rise);
	if (!tread && fract(q.x/1.5)>.67) row += 1.;
	float light = mod(row+floor(q.y),2.);
	vec2 rim = abs(fract(q)-.5);
	vec2 px = fwidth(q);
	float joint = max(smoothstep(.5-.035-px.x,.5-.02+px.x,rim.x),smoothstep(.5-.035-px.y,.5-.02+px.y,rim.y));
	// 멀어지면 줄눈과 바둑무늬가 고른 회색으로 섞인다.
	float far = smoothstep(.35,.9,max(px.x,px.y));
	vec3 pale = tread ? vec3(.47,.49,.50) : vec3(.44,.39,.29);
	vec3 dark = tread ? vec3(.225,.24,.26) : vec3(.125,.10,.082);
	vec3 col = mix(dark,pale,mix(light,.5,far));
	col = mix(col,vec3(.13,.125,.12),joint*(1.-far)*.7);
	float dirt = smoothstep(.2,.42,broad*.7+fine*.3);
	ALBEDO = col*(.72+.55*fine+.3*broad)*mix(.84,1.,dirt);
	ROUGHNESS = .82;
}
